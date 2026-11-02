import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';

class GhanaOccupation {
  final String code;
  final String display;
  final List<String> aliases;
  final String pathText;
  final String? matchedAlias;

  const GhanaOccupation({
    required this.code,
    required this.display,
    required this.aliases,
    required this.pathText,
    this.matchedAlias,
  });

  String get effectiveLabel =>
      (matchedAlias != null && matchedAlias!.trim().isNotEmpty)
          ? '${matchedAlias!.trim()} ($display)'
          : display;

  GhanaOccupation withMatchedAlias(String? alias) => GhanaOccupation(
        code: code,
        display: display,
        aliases: aliases,
        pathText: pathText,
        matchedAlias: alias,
      );

  factory GhanaOccupation.fromJson(Map<String, dynamic> json) =>
      GhanaOccupation(
        code: (json['code'] ?? '').toString(),
        display: (json['display'] ?? '').toString(),
        aliases: (json['aliases'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        pathText: (json['pathText'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'display': display,
        'aliases': aliases,
        'pathText': pathText,
      };
}

/// Offline-first, versioned reference service for the Ghana Statistical Service
/// August 2010 International Standard Classification of Occupations (ISCO).
class GhanaIscoReferenceService {
  static const String systemUri = 'urn:clinicos:ghana:codesystem:isco-2010';
  static const String datasetVersion = '2010-08';
  static const String attribution =
      'Ghana Statistical Service (August 2010) Structured Code List: ISCO';
  static const String _assetPath = 'assets/ghana-isco08.search-index.json';
  static const String _prefsCacheKey = 'healthos_ghana_isco_index_v2010_08';
  static const String _prefsVersionKey = 'healthos_ghana_isco_version';

  static List<GhanaOccupation>? _cachedOccupations;
  static Map<String, GhanaOccupation>? _byCode;
  static Future<List<GhanaOccupation>>? _inflightLoad;

  static bool get isLoaded =>
      _cachedOccupations != null && _cachedOccupations!.isNotEmpty;

  static List<GhanaOccupation> get cachedOccupations =>
      _cachedOccupations ?? const <GhanaOccupation>[];

  static GhanaOccupation? findByCode(String? code) {
    if (code == null || code.trim().isEmpty) return null;
    return _byCode?[code.trim()];
  }

  /// Initializes and indexes the Ghana ISCO 2010 dataset locally.
  /// Checks the bundled offline asset first, caches in memory, and synchronizes
  /// version metadata with SharedPreferences for controlled updates.
  static Future<List<GhanaOccupation>> ensureInitialized({
    bool forceReload = false,
  }) {
    if (!forceReload && isLoaded) {
      return Future.value(_cachedOccupations!);
    }
    if (!forceReload && _inflightLoad != null) {
      return _inflightLoad!;
    }
    _inflightLoad = _loadInternal(forceReload: forceReload);
    return _inflightLoad!;
  }

  static Future<List<GhanaOccupation>> _loadInternal({
    required bool forceReload,
  }) async {
    try {
      String? rawJson;

      // 1. Load from bundled application asset (fast & guaranteed offline)
      try {
        rawJson = await rootBundle
            .loadString(_assetPath)
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        rawJson = null;
      }

      // 2. Fallback to SharedPreferences local reference store if needed,
      // or persist the bundled asset into SharedPreferences for offline web/PWA caching.
      try {
        final prefs = await SharedPreferences.getInstance();
        final cachedVersion = prefs.getString(_prefsVersionKey);
        final cachedPayload = prefs.getString(_prefsCacheKey);

        if (rawJson == null &&
            cachedPayload != null &&
            cachedPayload.isNotEmpty) {
          rawJson = cachedPayload;
        } else if (rawJson != null &&
            (forceReload ||
                cachedVersion != datasetVersion ||
                cachedPayload == null)) {
          // Persist asynchronously without blocking UI
          unawaited(prefs.setString(_prefsVersionKey, datasetVersion));
          unawaited(prefs.setString(_prefsCacheKey, rawJson));
        }
      } catch (_) {
        // SharedPreferences failure should never block using the bundled asset
      }

      if (rawJson != null && rawJson.isNotEmpty) {
        final decoded = jsonDecode(rawJson) as List<dynamic>;
        final parsed = decoded
            .map(
              (e) =>
                  GhanaOccupation.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .where((o) => o.code.isNotEmpty && o.display.isNotEmpty)
            .toList(growable: false);

        if (parsed.isNotEmpty) {
          _indexOccupations(parsed);
          return parsed;
        }
      }

      throw StateError(
        'Ghana ISCO 2010 asset ($_assetPath) could not be loaded.',
      );
    } finally {
      _inflightLoad = null;
    }
  }

  /// Allows controlled reference-data updates while preserving offline fallback.
  static Future<void> applyControlledUpdate(
    List<GhanaOccupation> updatedDataset, {
    String version = datasetVersion,
  }) async {
    if (updatedDataset.isEmpty) return;
    _indexOccupations(updatedDataset);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsVersionKey, version);
      await prefs.setString(
        _prefsCacheKey,
        jsonEncode(updatedDataset.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static void _indexOccupations(List<GhanaOccupation> list) {
    _cachedOccupations = list;
    _byCode = {for (final item in list) item.code: item};
  }

  /// Ranked offline search across occupation code, unit group title, Ghana
  /// occupation aliases, and hierarchy path description.
  static List<GhanaOccupation> search(
    List<GhanaOccupation> source,
    String query, {
    String? majorGroupDigit,
    int limit = 80,
  }) {
    final filteredByGroup = (majorGroupDigit == null || majorGroupDigit.isEmpty)
        ? source
        : source.where((o) => o.code.startsWith(majorGroupDigit)).toList();

    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return filteredByGroup.take(limit).toList();
    }

    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final scored = <({GhanaOccupation item, int score})>[];

    for (final o in filteredByGroup) {
      final codeLower = o.code.toLowerCase();
      final displayLower = o.display.toLowerCase();
      final pathLower = o.pathText.toLowerCase();

      int bestScore = 0;
      String? bestAlias;

      if (codeLower == q) {
        bestScore = 1000;
      } else if (codeLower.startsWith(q)) {
        bestScore = 850;
      } else if (displayLower == q) {
        bestScore = 950;
      } else if (displayLower.startsWith(q)) {
        bestScore = 780;
      }

      for (final alias in o.aliases) {
        final aliasLower = alias.toLowerCase();
        if (aliasLower == q) {
          if (920 > bestScore) {
            bestScore = 920;
            bestAlias = alias;
          }
        } else if (aliasLower.startsWith(q)) {
          if (760 > bestScore) {
            bestScore = 760;
            bestAlias = alias;
          }
        } else if (aliasLower.contains(q)) {
          if (620 > bestScore) {
            bestScore = 620;
            bestAlias = alias;
          }
        } else if (tokens.length > 1 &&
            tokens.every((t) => aliasLower.contains(t))) {
          if (540 > bestScore) {
            bestScore = 540;
            bestAlias = alias;
          }
        }
      }

      if (bestScore == 0) {
        if (displayLower.contains(q)) {
          bestScore = 650;
        } else if (tokens.length > 1 &&
            tokens.every(
              (t) => displayLower.contains(t) || pathLower.contains(t),
            )) {
          bestScore = 500;
        } else if (pathLower.contains(q)) {
          bestScore = 400;
        }
      }

      if (bestScore > 0) {
        scored.add((
          item: o.withMatchedAlias(bestAlias),
          score: bestScore,
        ));
      }
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      return a.item.code.compareTo(b.item.code);
    });

    return scored.take(limit).map((e) => e.item).toList();
  }
}

/// Offline Ghana Statistical Service ISCO (2010) occupation selector.
class OccupationSearchField extends StatefulWidget {
  final String? selectedCode;
  final String? selectedDisplay;
  final ValueChanged<GhanaOccupation> onSelected;
  final VoidCallback? onCleared;

  const OccupationSearchField({
    super.key,
    required this.selectedCode,
    this.selectedDisplay,
    required this.onSelected,
    this.onCleared,
  });

  @override
  State<OccupationSearchField> createState() => _OccupationSearchFieldState();
}

class _OccupationSearchFieldState extends State<OccupationSearchField> {
  List<GhanaOccupation> _occupations =
      GhanaIscoReferenceService.cachedOccupations;
  bool _isLoading = !GhanaIscoReferenceService.isLoaded;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (!GhanaIscoReferenceService.isLoaded) {
      _loadDataset();
    }
  }

  Future<void> _loadDataset({bool forceReload = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await GhanaIscoReferenceService.ensureInitialized(
        forceReload: forceReload,
      );
      if (!mounted) return;
      setState(() {
        _occupations = list;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Unable to load offline Ghana ISCO 2010 dataset. Tap Retry to reload.';
      });
    }
  }

  Future<void> _openPicker() async {
    if (_occupations.isEmpty) {
      await _loadDataset(forceReload: true);
      if (!mounted || _occupations.isEmpty) return;
    }
    final selected = await showModalBottomSheet<GhanaOccupation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _OccupationSheet(
        occupations: _occupations,
        selectedCode: widget.selectedCode,
      ),
    );
    if (selected != null && mounted) {
      widget.onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    final matched = GhanaIscoReferenceService.findByCode(widget.selectedCode) ??
        _occupations
            .where((o) => o.code == widget.selectedCode)
            .firstOrNull;
    final hasSelection =
        (widget.selectedCode != null && widget.selectedCode!.trim().isNotEmpty);
    final displayLabel = matched != null
        ? '${matched.code} · ${(widget.selectedDisplay != null && widget.selectedDisplay!.trim().isNotEmpty) ? widget.selectedDisplay! : matched.display}'
        : hasSelection
            ? '${widget.selectedCode} · ${widget.selectedDisplay ?? "Selected occupation"}'
            : null;

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(GSSpacing.md),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 20),
                const SizedBox(width: GSSpacing.sm),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _loadDataset(forceReload: true),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: _isLoading ? null : _openPicker,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Primary Economic Occupation (Ghana ISCO 2010)',
          prefixIcon: const Icon(Icons.work_outline),
          suffixIcon: _isLoading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasSelection && widget.onCleared != null)
                      IconButton(
                        tooltip: 'Clear occupation',
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: widget.onCleared,
                      ),
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(Icons.search),
                    ),
                  ],
                ),
          helperText:
              'Offline GSS ISCO 2010 (${_occupations.isNotEmpty ? "${_occupations.length} unit groups" : "v2010-08"}) — search by job title, alias, or 4-digit code',
        ),
        child: Text(
          displayLabel ??
              (_isLoading
                  ? 'Initializing offline Ghana ISCO 2010 index…'
                  : 'Search occupation name, description, or ISCO code'),
          style: TextStyle(
            fontSize: 16,
            fontWeight:
                displayLabel != null ? FontWeight.w600 : FontWeight.w400,
            color: displayLabel != null ? brand.text : brand.muted,
          ),
        ),
      ),
    );
  }
}

class _OccupationSheet extends StatefulWidget {
  final List<GhanaOccupation> occupations;
  final String? selectedCode;

  const _OccupationSheet({
    required this.occupations,
    this.selectedCode,
  });

  @override
  State<_OccupationSheet> createState() => _OccupationSheetState();
}

class _OccupationSheetState extends State<_OccupationSheet> {
  static const List<({String digit, String label})> _majorGroups = [
    (digit: '', label: 'All Groups'),
    (digit: '1', label: '1 · Managers'),
    (digit: '2', label: '2 · Professionals'),
    (digit: '3', label: '3 · Technicians'),
    (digit: '4', label: '4 · Clerical'),
    (digit: '5', label: '5 · Service & Sales'),
    (digit: '6', label: '6 · Agriculture & Fishery'),
    (digit: '7', label: '7 · Craft & Trades'),
    (digit: '8', label: '8 · Plant & Machine'),
    (digit: '9', label: '9 · Elementary'),
    (digit: '0', label: '0 · Armed Forces'),
  ];

  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedMajorGroup = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);
    final results = GhanaIscoReferenceService.search(
      widget.occupations,
      _query,
      majorGroupDigit: _selectedMajorGroup,
      limit: 100,
    );

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.86,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ghana ISCO 2010 Occupation Classification',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: brand.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${GhanaIscoReferenceService.attribution} • v${GhanaIscoReferenceService.datasetVersion} (${widget.occupations.length} unit groups)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              style: const TextStyle(fontSize: 16),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                labelText: 'Search occupation name, alias, description or code',
                hintText: 'e.g. Trader, Teacher, Nurse, Farmer, Kayaye, 2211…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: _majorGroups.map((group) {
                final isSelected = _selectedMajorGroup == group.digit;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(group.label),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => _selectedMajorGroup = group.digit);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No occupation matched "$_query". Try searching by broader role (e.g. trader, driver, farmer, nurse) or switching the major group filter above.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: brand.muted,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final o = results[index];
                      final isCurrent = o.code == widget.selectedCode;
                      final primaryTitle = o.matchedAlias ?? o.display;
                      return ListTile(
                        selected: isCurrent,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? brand.accent
                                : brand.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            o.code,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: isCurrent ? Colors.white : brand.primary,
                            ),
                          ),
                        ),
                        title: Text(
                          primaryTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (o.matchedAlias != null)
                              Text(
                                'Unit Group: ${o.display}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: brand.primary,
                                ),
                              ),
                            Text(
                              o.pathText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: brand.muted,
                              ),
                            ),
                          ],
                        ),
                        trailing: isCurrent
                            ? Icon(Icons.check_circle, color: brand.accent)
                            : const Icon(Icons.chevron_right, size: 18),
                        onTap: () => Navigator.of(context).pop(o),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
