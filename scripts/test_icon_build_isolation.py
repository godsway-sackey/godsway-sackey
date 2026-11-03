"""Regression checks: ordinary PWA hub builds must not mutate app web/ sources."""

import importlib.util
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest.mock import patch


SCRIPT_DIR = Path(__file__).resolve().parent
GENERATOR = SCRIPT_DIR / "generate_app_icons.py"
HUB = SCRIPT_DIR / "deploy_gs_app_hub.py"
SIX_OUTPUTS = (
    "favicon.png", "favicon.ico",
    "icons/Icon-192.png", "icons/Icon-512.png",
    "icons/Icon-maskable-192.png", "icons/Icon-maskable-512.png",
)


class _FakeImage:
    def resize(self, dimensions, resampling):
        return self

    def save(self, dest, *args, **kwargs):
        Path(dest).write_bytes(b"synthetic-icon")


def _load_generator_without_pillow():
    # The behavior under test is output isolation, not rasterization.
    image = types.ModuleType("PIL.Image")
    image.Resampling = types.SimpleNamespace(LANCZOS=1)
    draw = types.ModuleType("PIL.ImageDraw")
    pillow = types.ModuleType("PIL")
    pillow.Image = image
    pillow.ImageDraw = draw
    spec = importlib.util.spec_from_file_location("gs_icon_generator_test", GENERATOR)
    assert spec and spec.loader
    module = importlib.util.module_from_spec(spec)
    with patch.dict(sys.modules, {
        "PIL": pillow, "PIL.Image": image, "PIL.ImageDraw": draw,
    }):
        spec.loader.exec_module(module)
    return module


class PwaIconSourceIsolationTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.generator = _load_generator_without_pillow()
        self.root_patcher = patch.object(self.generator, "ROOT", self.root)
        self.root_patcher.start()
        self.addCleanup(self.root_patcher.stop)
        self.render_patcher = patch.object(
            self.generator, "create_supersampled_icon", return_value=_FakeImage()
        )
        self.render_patcher.start()
        self.addCleanup(self.render_patcher.stop)

    def test_build_only_generates_six_icons_without_touching_source(self):
        src = self.root / "apps/wealth/web"
        src.mkdir(parents=True)
        original = src / "favicon.png"
        original.write_bytes(b"original-user-icon")
        source_icon = src / "icons/Icon-192.png"
        source_icon.parent.mkdir()
        source_icon.write_bytes(b"original-user-pwa-icon")
        build = self.root / "apps/wealth/build/web"
        build.mkdir(parents=True)

        self.generator.generate_for_app("wealth", build_only=True)

        self.assertEqual(original.read_bytes(), b"original-user-icon")
        self.assertEqual(source_icon.read_bytes(), b"original-user-pwa-icon")
        self.assertFalse((src / "favicon.ico").exists())
        self.assertFalse((src / "icons/Icon-512.png").exists())
        for rel in SIX_OUTPUTS:
            with self.subTest(rel=rel):
                self.assertEqual((build / rel).read_bytes(), b"synthetic-icon")

    def test_build_only_does_not_create_untracked_smartsusu_source(self):
        web = self.root / "apps/smartsusu/web"
        build = self.root / "apps/smartsusu/build/web"
        build.mkdir(parents=True)

        self.generator.generate_for_app("smartsusu", build_only=True)

        self.assertFalse(web.exists())
        self.assertTrue((build / "favicon.png").is_file())
        self.assertTrue((build / "icons/Icon-maskable-512.png").is_file())

    def test_build_only_requires_real_generated_output(self):
        with self.assertRaises(FileNotFoundError):
            self.generator.generate_for_app("wealth", build_only=True)
        self.assertFalse((self.root / "apps/wealth/web").exists())

    def test_explicit_manual_generation_can_write_source(self):
        self.generator.generate_for_app("smartsusu")
        web = self.root / "apps/smartsusu/web"
        for rel in SIX_OUTPUTS:
            with self.subTest(rel=rel):
                self.assertTrue((web / rel).is_file())

    def test_hub_generates_after_flutter_build_and_never_writes_bootstrap(self):
        source = HUB.read_text(encoding="utf-8")
        self.assertLess(
            source.index("command(*build_args, cwd=source"),
            source.index('"--build-only", "--app", slug'),
        )
        self.assertNotIn("app_bs.write_text(", source)
        self.assertNotIn(
            'subprocess.run([sys.executable, str(ROOT / "scripts/generate_app_icons.py")]',
            source,
        )


if __name__ == "__main__":
    unittest.main()
