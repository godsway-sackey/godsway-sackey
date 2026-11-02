#!/usr/bin/env python3
"""
Merges the 13 HealthOS-specific packages from packages/ directly into apps/HealthOS/
so HealthOS becomes a self-contained application, while leaving only true shared packages
in packages/ (gs_brand, gs_ui, gs_admin, gs_storage, gs_mpi).
"""
import os
import shutil
import re

REPO_ROOT = '/Users/gee/Projects/godsway-sackey'
PACKAGES_DIR = os.path.join(REPO_ROOT, 'packages')
HEALTHOS_DIR = os.path.join(REPO_ROOT, 'apps', 'HealthOS')
MODULES_DIR = os.path.join(HEALTHOS_DIR, 'lib', 'src', 'modules')

PACKAGE_MAP = {
    'gs_country_profiles': 'country_profiles',
    'gs_domain_common': 'domain_common',
    'gs_facility_domain': 'facility_domain',
    'gs_healthos_client_portal': 'client_portal',
    'gs_healthos_core': 'core',
    'gs_healthos_health_promotion': 'health_promotion',
    'gs_healthos_hts': 'hts',
    'gs_healthos_onboarding': 'onboarding',
    'gs_healthos_rch': 'rch',
    'gs_healthos_ui': 'ui',
    'gs_patient_identity': 'patient_identity',
    'gs_reporting_engine': 'reporting_engine',
    'gs_screening_domain': 'screening_domain',
}

def migrate():
    os.makedirs(MODULES_DIR, exist_ok=True)
    
    # 1. Copy source code, tests, and assets
    for pkg_name, module_name in PACKAGE_MAP.items():
        pkg_path = os.path.join(PACKAGES_DIR, pkg_name)
        target_module_path = os.path.join(MODULES_DIR, module_name)
        
        # Copy lib/ contents
        lib_src = os.path.join(pkg_path, 'lib')
        if os.path.exists(lib_src):
            if os.path.exists(target_module_path):
                shutil.rmtree(target_module_path)
            shutil.copytree(lib_src, target_module_path)
            print(f"Copied {pkg_name}/lib to {target_module_path}")
            
        # Copy assets/
        assets_src = os.path.join(pkg_path, 'assets')
        if os.path.exists(assets_src):
            target_assets = os.path.join(HEALTHOS_DIR, 'assets', 'modules', module_name)
            os.makedirs(os.path.dirname(target_assets), exist_ok=True)
            if os.path.exists(target_assets):
                shutil.rmtree(target_assets)
            shutil.copytree(assets_src, target_assets)
            print(f"Copied {pkg_name}/assets to {target_assets}")

        # Copy test/
        test_src = os.path.join(pkg_path, 'test')
        if os.path.exists(test_src):
            target_test = os.path.join(HEALTHOS_DIR, 'test', 'modules', module_name)
            os.makedirs(os.path.dirname(target_test), exist_ok=True)
            if os.path.exists(target_test):
                shutil.rmtree(target_test)
            shutil.copytree(test_src, target_test)
            print(f"Copied {pkg_name}/test to {target_test}")

    # 2. Create barrel files in apps/HealthOS/lib/
    # This allows `package:health_centre_app/gs_healthos_rch.dart` to work transparently
    for pkg_name, module_name in PACKAGE_MAP.items():
        barrel_file = os.path.join(HEALTHOS_DIR, 'lib', f'{pkg_name}.dart')
        # Find entrypoint in module
        module_path = os.path.join(MODULES_DIR, module_name)
        target_dart = None
        for candidate in [f'{pkg_name}.dart', f'{module_name}.dart', f'{pkg_name.replace("gs_", "")}.dart', f'{pkg_name.replace("gs_healthos_", "healthos_")}.dart']:
            if os.path.exists(os.path.join(module_path, candidate)):
                target_dart = candidate
                break
        if not target_dart:
            candidates = [f for f in os.listdir(module_path) if f.endswith('.dart')]
            target_dart = candidates[0] if candidates else 'src/index.dart'
            
        content = f"library {pkg_name};\n\nexport 'src/modules/{module_name}/{target_dart}';\n"
        with open(barrel_file, 'w') as f:
            f.write(content)
        print(f"Created barrel file: lib/{pkg_name}.dart -> src/modules/{module_name}/{target_dart}")

    # 3. Rewrite imports across apps/HealthOS
    # Replace package:gs_<name>/ with package:health_centre_app/
    # or direct barrel imports
    file_count = 0
    replacement_count = 0
    
    for check_dir in [os.path.join(HEALTHOS_DIR, 'lib'), os.path.join(HEALTHOS_DIR, 'test')]:
        for root, _, files in os.walk(check_dir):
            for file in files:
                if file.endswith('.dart'):
                    file_path = os.path.join(root, file)
                    with open(file_path, 'r', errors='ignore') as f:
                        text = f.read()
                    
                    new_text = text
                    for pkg_name, module_name in PACKAGE_MAP.items():
                        # Pattern 1: package:pkg_name/pkg_name.dart -> package:health_centre_app/pkg_name.dart
                        pattern1 = f'package:{pkg_name}/{pkg_name}.dart'
                        replacement1 = f'package:health_centre_app/{pkg_name}.dart'
                        
                        # Pattern 2: package:pkg_name/src/ -> package:health_centre_app/src/modules/module_name/src/
                        pattern2 = f'package:{pkg_name}/src/'
                        replacement2 = f'package:health_centre_app/src/modules/{module_name}/src/'

                        # Pattern 3: package:pkg_name/ -> package:health_centre_app/src/modules/module_name/
                        pattern3 = f'package:{pkg_name}/'
                        replacement3 = f'package:health_centre_app/src/modules/{module_name}/'
                        
                        if pattern1 in new_text:
                            new_text = new_text.replace(pattern1, replacement1)
                        if pattern2 in new_text:
                            new_text = new_text.replace(pattern2, replacement2)
                        if pattern3 in new_text:
                            new_text = new_text.replace(pattern3, replacement3)

                    if new_text != text:
                        with open(file_path, 'w') as f:
                            f.write(new_text)
                        file_count += 1
                        replacement_count += 1

    print(f"Updated imports in {file_count} files in HealthOS.")

    # 4. Update apps/HealthOS/pubspec.yaml
    pubspec_path = os.path.join(HEALTHOS_DIR, 'pubspec.yaml')
    with open(pubspec_path, 'r') as f:
        pubspec_lines = f.readlines()
        
    new_pubspec_lines = []
    skip = False
    for line in pubspec_lines:
        line_stripped = line.strip()
        matched_pkg = False
        for pkg in PACKAGE_MAP.keys():
            if line_stripped == f'{pkg}:':
                matched_pkg = True
                skip = True
                break
        if matched_pkg:
            continue
        if skip and ('path:' in line or line.startswith('    path:')):
            skip = False
            continue
        skip = False
        new_pubspec_lines.append(line)
        
    with open(pubspec_path, 'w') as f:
        f.writelines(new_pubspec_lines)
    print("Updated apps/HealthOS/pubspec.yaml (removed 13 path dependencies).")

if __name__ == '__main__':
    migrate()

