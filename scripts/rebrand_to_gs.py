#!/usr/bin/env python3
"""
Rebrand all Soos identifiers to Gs across the Godsway Sackey portfolio
while preserving 100% backward compatibility via typedefs and re-exports.
"""
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# 1. Update gs_admin/lib/src/models/user_role.dart
user_role_path = ROOT / 'packages/gs_admin/lib/src/models/user_role.dart'
if user_role_path.exists():
    text = user_role_path.read_text(encoding='utf-8')
    text = text.replace('class SoosRole', 'class GsRole')
    text = text.replace('class SoosUser', 'class GsUser')
    text = text.replace('SoosRole', 'GsRole')
    text = text.replace('SoosUser', 'GsUser')
    if 'typedef SoosRole = GsRole;' not in text:
        text += '\n\n// Backward compatibility aliases\ntypedef SoosRole = GsRole;\ntypedef SoosUser = GsUser;\ntypedef gsRole = GsRole;\ntypedef gsUser = GsUser;\n'
    user_role_path.write_text(text, encoding='utf-8')
    print('Updated user_role.dart')

# 2. Update gs_admin/lib/src/services/auth_service.dart
auth_service_path = ROOT / 'packages/gs_admin/lib/src/services/auth_service.dart'
if auth_service_path.exists():
    text = auth_service_path.read_text(encoding='utf-8')
    text = text.replace('class SoosAuthService', 'class GsAuthService')
    text = text.replace('SoosAuthService', 'GsAuthService')
    text = text.replace('SoosRole', 'GsRole')
    text = text.replace('SoosUser', 'GsUser')
    if 'typedef SoosAuthService = GsAuthService;' not in text:
        text += '\n\n// Backward compatibility aliases\ntypedef SoosAuthService = GsAuthService;\ntypedef gsAuthService = GsAuthService;\n'
    auth_service_path.write_text(text, encoding='utf-8')
    print('Updated auth_service.dart')

# 3. Update gs_admin/lib/src/services/data_portability_service.dart
data_port_path = ROOT / 'packages/gs_admin/lib/src/services/data_portability_service.dart'
if data_port_path.exists():
    text = data_port_path.read_text(encoding='utf-8')
    text = text.replace('class SoosDataPortabilityService', 'class GsDataPortabilityService')
    text = text.replace('SoosDataPortabilityService', 'GsDataPortabilityService')
    if 'typedef SoosDataPortabilityService = GsDataPortabilityService;' not in text:
        text += '\n\n// Backward compatibility aliases\ntypedef SoosDataPortabilityService = GsDataPortabilityService;\ntypedef gsDataPortabilityService = GsDataPortabilityService;\n'
    data_port_path.write_text(text, encoding='utf-8')
    print('Updated data_portability_service.dart')

# 4. Update gs_admin/lib/src/services/backup_service.dart
backup_service_path = ROOT / 'packages/gs_admin/lib/src/services/backup_service.dart'
if backup_service_path.exists():
    text = backup_service_path.read_text(encoding='utf-8')
    text = text.replace('class SoosBackupInspectionResult', 'class GsBackupInspectionResult')
    text = text.replace('class SoosBackupService', 'class GsBackupService')
    text = text.replace('SoosBackupInspectionResult', 'GsBackupInspectionResult')
    text = text.replace('SoosBackupService', 'GsBackupService')
    # Support both gsBackupHeader and soosBackupHeader
    text = text.replace("'soosBackupHeader'", "'gsBackupHeader'")
    text = text.replace("payload['gsBackupHeader'] as Map<String, dynamic>?",
                        "(payload['gsBackupHeader'] ?? payload['soosBackupHeader']) as Map<String, dynamic>?")
    if 'typedef SoosBackupService = GsBackupService;' not in text:
        text += '\n\n// Backward compatibility aliases\ntypedef SoosBackupService = GsBackupService;\ntypedef SoosBackupInspectionResult = GsBackupInspectionResult;\ntypedef gsBackupService = GsBackupService;\ntypedef gsBackupInspectionResult = GsBackupInspectionResult;\n'
    backup_service_path.write_text(text, encoding='utf-8')
    print('Updated backup_service.dart')

# 5. Update gs_admin/lib/src/services/telemetry_service.dart
telemetry_service_path = ROOT / 'packages/gs_admin/lib/src/services/telemetry_service.dart'
if telemetry_service_path.exists():
    text = telemetry_service_path.read_text(encoding='utf-8')
    text = text.replace('class SoosTelemetryService', 'class GsTelemetryService')
    text = text.replace('SoosTelemetryService', 'GsTelemetryService')
    if 'typedef SoosTelemetryService = GsTelemetryService;' not in text:
        text += '\n\n// Backward compatibility aliases\ntypedef SoosTelemetryService = GsTelemetryService;\ntypedef gsTelemetryService = GsTelemetryService;\n'
    telemetry_service_path.write_text(text, encoding='utf-8')
    print('Updated telemetry_service.dart')

# 6. Create gs_admin/lib/src/ui/gs_pin_auth_screen.dart & update soos_pin_auth_screen.dart
soos_pin_auth_path = ROOT / 'packages/gs_admin/lib/src/ui/soos_pin_auth_screen.dart'
gs_pin_auth_path = ROOT / 'packages/gs_admin/lib/src/ui/gs_pin_auth_screen.dart'
if soos_pin_auth_path.exists():
    text = soos_pin_auth_path.read_text(encoding='utf-8')
    text = text.replace('class SoosPinAuthScreen', 'class GsPinAuthScreen')
    text = text.replace('_SoosPinAuthScreenState', '_GsPinAuthScreenState')
    text = text.replace('SoosPinAuthScreen', 'GsPinAuthScreen')
    text = text.replace('SoosColors', 'GsColors')
    text = text.replace('SoosSizes', 'GsSizes')
    text = text.replace('SoosTelemetryService', 'GsTelemetryService')
    if 'typedef SoosPinAuthScreen = GsPinAuthScreen;' not in text:
        text += '\n\n// Backward compatibility aliases\ntypedef SoosPinAuthScreen = GsPinAuthScreen;\ntypedef gsPinAuthScreen = GsPinAuthScreen;\n'
    gs_pin_auth_path.write_text(text, encoding='utf-8')
    soos_pin_auth_path.write_text("export 'gs_pin_auth_screen.dart';\n", encoding='utf-8')
    print('Created gs_pin_auth_screen.dart and updated soos_pin_auth_screen.dart')

# 7. Update management views in gs_admin/lib/src/ui/
views = [
    ('roles_management_view.dart', 'SoosRolesManagementView', 'GsRolesManagementView'),
    ('users_management_view.dart', 'SoosUsersManagementView', 'GsUsersManagementView'),
    ('backup_restore_view.dart', 'SoosBackupRestoreView', 'GsBackupRestoreView'),
    ('data_portability_view.dart', 'SoosDataPortabilityView', 'GsDataPortabilityView'),
]
for fname, old_name, new_name in views:
    vpath = ROOT / f'packages/gs_admin/lib/src/ui/{fname}'
    if vpath.exists():
        text = vpath.read_text(encoding='utf-8')
        text = text.replace(f'class {old_name}', f'class {new_name}')
        text = text.replace(f'_{old_name}State', f'_{new_name}State')
        text = text.replace(old_name, new_name)
        text = text.replace('SoosColors', 'GsColors')
        text = text.replace('SoosSizes', 'GsSizes')
        text = text.replace('SoosRole', 'GsRole')
        text = text.replace('SoosUser', 'GsUser')
        text = text.replace('SoosAuthService', 'GsAuthService')
        text = text.replace('SoosBackupService', 'GsBackupService')
        text = text.replace('SoosDataPortabilityService', 'GsDataPortabilityService')
        text = text.replace('SoosPanel', 'GsPanel')
        text = text.replace('SoosCard', 'GsCard')
        text = text.replace('SoosSectionTitle', 'GsSectionTitle')
        text = text.replace('SoosLargeAction', 'GsLargeAction')
        text = text.replace('SoosFooter', 'GsFooter')
        if f'typedef {old_name} = {new_name};' not in text:
            text += f'\n\n// Backward compatibility aliases\ntypedef {old_name} = {new_name};\n'
        vpath.write_text(text, encoding='utf-8')
        print(f'Updated {fname}')

# 8. Update packages/gs_admin/lib/gs_admin.dart and soos_admin.dart
admin_barrel = ROOT / 'packages/gs_admin/lib/gs_admin.dart'
admin_barrel.write_text("""library gs_admin;

export 'src/phone_formatter.dart';
export 'src/models/user_role.dart';
export 'src/services/auth_service.dart';
export 'src/services/backup_service.dart';
export 'src/services/data_portability_service.dart';
export 'src/services/telemetry_service.dart';
export 'src/ui/gs_pin_auth_screen.dart';
export 'src/ui/soos_pin_auth_screen.dart';
export 'src/ui/users_management_view.dart';
export 'src/ui/roles_management_view.dart';
export 'src/ui/backup_restore_view.dart';
export 'src/ui/data_portability_view.dart';
""", encoding='utf-8')

admin_soos_barrel = ROOT / 'packages/gs_admin/lib/soos_admin.dart'
admin_soos_barrel.write_text("export 'gs_admin.dart';\n", encoding='utf-8')

# 9. Update packages/gs_app_contracts
app_manifest_path = ROOT / 'packages/gs_app_contracts/lib/src/app_manifest.dart'
if app_manifest_path.exists():
    text = app_manifest_path.read_text(encoding='utf-8')
    text = text.replace('SoosPermission', 'GsPermission')
    if 'typedef SoosPermission = GsPermission;' not in text:
        text += '\n\n// Backward compatibility aliases\ntypedef SoosPermission = GsPermission;\ntypedef gsPermission = GsPermission;\n'
    app_manifest_path.write_text(text, encoding='utf-8')
    print('Updated app_manifest.dart')

# 10. Update all occurrences across all dart files in apps, packages, test
REPLACEMENTS = [
    # Fix store syntax: experimental null-aware element
    (r'rows: \[\.\.\.shiftHistory, \?activeShift\]', 'rows: [...shiftHistory, if (activeShift != null) activeShift!]'),
    # Fix duplicate wildcard parameter in older Dart
    (r'separatorBuilder:\s*\(\s*_\s*,\s*_\s*\)\s*=>', 'separatorBuilder: (_, __) =>'),
    (r'errorBuilder:\s*\(\s*_\s*,\s*_\s*,\s*_\s*\)\s*=>', 'errorBuilder: (_, __, ___) =>'),
    # BottomNav (exclude typedef Soos...)
    (r'(?<!typedef )SoosBottomNav\b', 'GsBottomNav'),
    (r'(?<!typedef )soosBottomNav\b', 'gsBottomNav'),
    (r'(?<!typedef )SoosNavItem\b', 'GsNavItem'),
    (r'(?<!typedef )soosNavItem\b', 'gsNavItem'),
    # Brand & Design Tokens
    (r'(?<!typedef )SoosColors\b', 'GsColors'),
    (r'(?<!typedef )soosColors\b', 'gsColors'),
    (r'(?<!typedef )SoosSizes\b', 'GsSizes'),
    (r'(?<!typedef )soosSizes\b', 'gsSizes'),
    (r'(?<!typedef )SoosTheme\b', 'GsTheme'),
    (r'(?<!typedef )soosTheme\b', 'gsTheme'),
    # UI Components
    (r'(?<!typedef )SoosPanel\b', 'GsPanel'),
    (r'(?<!typedef )soosPanel\b', 'gsPanel'),
    (r'(?<!typedef )SoosGlassCard\b', 'GsGlassCard'),
    (r'(?<!typedef )soosGlassCard\b', 'gsGlassCard'),
    (r'(?<!typedef )SoosCard\b', 'GsCard'),
    (r'(?<!typedef )soosCard\b', 'gsCard'),
    (r'(?<!typedef )SoosBadge\b', 'GsBadge'),
    (r'(?<!typedef )soosBadge\b', 'gsBadge'),
    (r'(?<!typedef )SoosPrimaryButton\b', 'GsPrimaryButton'),
    (r'(?<!typedef )soosPrimaryButton\b', 'gsPrimaryButton'),
    (r'(?<!typedef )SoosSectionTitle\b', 'GsSectionTitle'),
    (r'(?<!typedef )soosSectionTitle\b', 'gsSectionTitle'),
    (r'(?<!typedef )SoosLargeAction\b', 'GsLargeAction'),
    (r'(?<!typedef )soosLargeAction\b', 'gsLargeAction'),
    (r'(?<!typedef )SoosFooter\b', 'GsFooter'),
    (r'(?<!typedef )soosFooter\b', 'gsFooter'),
    # Admin & Auth
    (r'(?<!typedef )SoosPinAuthScreen\b', 'GsPinAuthScreen'),
    (r'(?<!typedef )soosPinAuthScreen\b', 'gsPinAuthScreen'),
    (r'\b_SoosPinAuthScreenState\b', '_GsPinAuthScreenState'),
    (r'(?<!typedef )SoosAuthService\b', 'GsAuthService'),
    (r'(?<!typedef )soosAuthService\b', 'gsAuthService'),
    (r'(?<!typedef )SoosUser\b', 'GsUser'),
    (r'(?<!typedef )soosUser\b', 'gsUser'),
    (r'(?<!typedef )SoosRole\b', 'GsRole'),
    (r'(?<!typedef )soosRole\b', 'gsRole'),
    (r'(?<!typedef )SoosPermission\b', 'GsPermission'),
    (r'(?<!typedef )soosPermission\b', 'gsPermission'),
    (r'(?<!typedef )SoosDataPortabilityService\b', 'GsDataPortabilityService'),
    (r'(?<!typedef )soosDataPortabilityService\b', 'gsDataPortabilityService'),
    (r'(?<!typedef )SoosBackupService\b', 'GsBackupService'),
    (r'(?<!typedef )soosBackupService\b', 'gsBackupService'),
    (r'(?<!typedef )SoosBackupInspectionResult\b', 'GsBackupInspectionResult'),
    (r'(?<!typedef )soosBackupInspectionResult\b', 'gsBackupInspectionResult'),
    (r'(?<!typedef )SoosTelemetryService\b', 'GsTelemetryService'),
    (r'(?<!typedef )soosTelemetryService\b', 'gsTelemetryService'),
    (r'(?<!typedef )SoosRolesManagementView\b', 'GsRolesManagementView'),
    (r'(?<!typedef )SoosUsersManagementView\b', 'GsUsersManagementView'),
    (r'(?<!typedef )SoosBackupRestoreView\b', 'GsBackupRestoreView'),
    (r'(?<!typedef )SoosDataPortabilityView\b', 'GsDataPortabilityView'),
    # App classes
    (r'\bSoosChurchApp\b', 'GsChurchApp'),
    (r'\b_SoosChurchAppState\b', '_GsChurchAppState'),
    (r'\bSoosOpenQualApp\b', 'GsOpenQualApp'),
    (r'\b_SoosOpenQualAppState\b', '_GsOpenQualAppState'),
    # Clean up self-typedefs if any
    (r'typedef Gs(\w+) = Gs\1;', r'typedef Soos\1 = Gs\1;'),
]

modified_count = 0
for root_dir, dirs, files in os.walk(ROOT):
    if any(skip in root_dir for skip in ['.git', 'build', '.dart_tool', '.system_generated', 'node_modules']):
        continue
    for f in files:
        if f.endswith('.dart'):
            path = Path(root_dir) / f
            try:
                content = path.read_text(encoding='utf-8')
                new_content = content
                for pattern, repl in REPLACEMENTS:
                    new_content = re.sub(pattern, repl, new_content)
                if new_content != content:
                    path.write_text(new_content, encoding='utf-8')
                    modified_count += 1
            except Exception as e:
                print(f'Error processing {path}: {e}')

print(f'Rebrand pass completed! Modified {modified_count} Dart files.')
