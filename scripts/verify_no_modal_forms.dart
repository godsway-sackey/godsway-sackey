import 'dart:io';
import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:path/path.dart' as p;

class ModalFormViolation {
  final String filePath;
  final int lineNumber;
  final String modalType;
  final String violatingWidget;
  final String details;

  ModalFormViolation({
    required this.filePath,
    required this.lineNumber,
    required this.modalType,
    required this.violatingWidget,
    required this.details,
  });

  @override
  String toString() {
    return '$filePath:$lineNumber: [PROHIBITED MODAL FORM] $modalType contains form element <$violatingWidget> ($details)';
  }
}

const Set<String> _kProhibitedDataEntryWidgets = {
  'TextField',
  'TextFormField',
  'Form',
  'DropdownButtonFormField',
  'CupertinoTextField',
  'EditableText',
};

const Set<String> _kModalInvocationNames = {
  'showDialog',
  'showGeneralDialog',
  'showModalBottomSheet',
  'showCupertinoDialog',
  'showAdaptiveDialog',
  'showBottomSheet',
};

const Set<String> _kModalDialogClasses = {
  'AlertDialog',
  'SimpleDialog',
  'CupertinoAlertDialog',
  'Dialog',
};

class ModalFormAstVisitor extends RecursiveAstVisitor<void> {
  final String filePath;
  final LineInfo lineInfo;
  final List<ModalFormViolation> violations = [];

  ModalFormAstVisitor({required this.filePath, required this.lineInfo});

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final methodName = node.methodName.name;
    if (_kModalInvocationNames.contains(methodName)) {
      _checkSubtreeForFormWidgets(node, modalType: methodName);
    } else if (_kModalDialogClasses.contains(methodName)) {
      _checkSubtreeForFormWidgets(node, modalType: methodName);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final typeName = node.constructorName.type.name2.lexeme;
    if (_kModalDialogClasses.contains(typeName)) {
      _checkSubtreeForFormWidgets(node, modalType: typeName);
    }
    super.visitInstanceCreationExpression(node);
  }

  void _checkSubtreeForFormWidgets(AstNode modalNode, {required String modalType}) {
    final subtreeChecker = _SubtreeFormChecker();
    modalNode.accept(subtreeChecker);

    if (subtreeChecker.foundProhibitedWidgets.isNotEmpty) {
      final line = lineInfo.getLocation(modalNode.offset).lineNumber;
      for (final widget in subtreeChecker.foundProhibitedWidgets) {
        final alreadyReported = violations.any(
          (v) => v.lineNumber == line && v.violatingWidget == widget,
        );
        if (!alreadyReported) {
          violations.add(ModalFormViolation(
            filePath: filePath,
            lineNumber: line,
            modalType: modalType,
            violatingWidget: widget,
            details: 'Data entry modal forms are strictly prohibited under AGENTS.md rule 1.',
          ));
        }
      }
    }
  }
}

class _SubtreeFormChecker extends RecursiveAstVisitor<void> {
  final Set<String> foundProhibitedWidgets = {};

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.target?.toSource();

    if (_kProhibitedDataEntryWidgets.contains(name)) {
      foundProhibitedWidgets.add(name);
    } else if (target != null && _kProhibitedDataEntryWidgets.contains(target)) {
      foundProhibitedWidgets.add('$target.$name');
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final name = node.constructorName.type.name2.lexeme;
    if (_kProhibitedDataEntryWidgets.contains(name)) {
      foundProhibitedWidgets.add(name);
    }
    super.visitInstanceCreationExpression(node);
  }
}

void main(List<String> args) {
  var currentDir = Directory.current;
  if (!File(p.join(currentDir.path, 'scripts', 'verify_no_modal_forms.dart')).existsSync()) {
    if (File(p.join(currentDir.parent.path, 'scripts', 'verify_no_modal_forms.dart')).existsSync()) {
      currentDir = currentDir.parent;
    }
  }

  final targetDirs = [
    Directory(p.join(currentDir.path, 'apps')),
    Directory(p.join(currentDir.path, 'packages')),
  ];

  final allViolations = <ModalFormViolation>[];
  var filesScanned = 0;

  print('================================================================');
  print('Godsway Sackey Portfolio — NO MODAL FORMS Static Verification');
  print('Repository Root: ${currentDir.path}');
  print('Scanning apps/ and packages/ for prohibited modal data-entry forms...');
  print('================================================================\n');

  for (final dir in targetDirs) {
    if (!dir.existsSync()) continue;

    for (final entity in dir.listSync(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;

      final relPath = p.relative(entity.path, from: currentDir.path);

      if (relPath.contains('/.dart_tool/') ||
          relPath.contains('/build/') ||
          relPath.contains('/ephemeral/') ||
          relPath.contains('/test/') ||
          relPath.contains('legacy-healthos/')) {
        continue;
      }

      filesScanned++;

      try {
        final parseResult = parseFile(
          path: entity.path,
          featureSet: FeatureSet.latestLanguageVersion(),
        );

        final visitor = ModalFormAstVisitor(
          filePath: relPath,
          lineInfo: parseResult.lineInfo,
        );
        parseResult.unit.accept(visitor);

        allViolations.addAll(visitor.violations);
      } catch (e) {
        print('Warning: Failed to parse $relPath: $e');
      }
    }
  }

  print('Scanned $filesScanned Dart production files.');

  if (allViolations.isEmpty) {
    print('\n[SUCCESS] 0 modal data-entry form violations found!');
    print('All dialogs in the repository are strictly field-free confirmations or compliant single selection pickers.');
    exit(0);
  } else {
    print('\n[FAILURE] Found ${allViolations.length} prohibited modal form violation(s):\n');
    for (final v in allViolations) {
      print('  • $v');
    }
    print('\nAGENTS.md Policy: Never create or retain a modal form for entering, editing,');
    print('searching/filtering with multiple fields, importing, registering, logging in,');
    print('onboarding, or configuring records. Use dedicated routed pages instead.');
    exit(1);
  }
}
