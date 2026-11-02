import 'package:flutter/material.dart';
import '../models/health_promotion_models.dart';
import '../services/source_catalog.dart';

/// Generates source-aligned HTML for printing the two-spread Health Worker Register
class HealthPromotionRegisterHtmlBuilder {
  static String build({
    required Map<String, String> facilitySnapshot,
    required String month,
    required String year,
    required List<HealthPromotionSession> sessions,
  }) {
    final facilityName = facilitySnapshot['facilityName'] ?? '';
    final subdistrict = facilitySnapshot['subdistrict'] ?? '';
    final district = facilitySnapshot['district'] ?? '';
    final region = facilitySnapshot['region'] ?? '';

    final buffer = StringBuffer();
    buffer.writeln('<!doctype html><html><head><meta charset="utf-8">');
    buffer.writeln('<title>Health Promotion Register</title>');
    buffer.writeln('''<style>
@page { size: A4 landscape; margin: 6mm; }
* { box-sizing: border-box; }
body { font: 9px Arial, sans-serif; color: #111; background: white; margin: 0; }
.page { break-after: page; page-break-after: always; width: 100%; margin-bottom: 20px; }
.page:last-child { break-after: auto; page-break-after: auto; }
h1 { font-size: 13px; text-align: center; margin: 4px 0 8px; font-weight: bold; }
.meta { display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; font-size: 9px; margin-bottom: 6px; }
.meta b { border-bottom: 1px dotted #333; padding: 1px 4px; }
table { border-collapse: collapse; width: 100%; table-layout: fixed; font-size: 7.5px; }
td, th { border: 1px solid #444; padding: 3px 2px; vertical-align: middle; text-align: center; overflow-wrap: anywhere; }
th { background: #f3f4f6; font-weight: bold; }
td.left { text-align: left; }
.check { font-weight: bold; }
@media print { body { padding: 0; } }
</style></head><body>''');

    // --- Spread 1: Page 1/2 ---
    buffer.writeln('<section class="page">');
    buffer.writeln('<h1>HEALTH WORKER REGISTER FOR HEALTH PROMOTION ACTIVITIES — SPREAD 1/2</h1>');
    buffer.writeln('<div class="meta">');
    buffer.writeln('<div>NAME OF HEALTH FACILITY: <b>$facilityName</b></div>');
    buffer.writeln('<div>SUB-DISTRICT: <b>$subdistrict</b></div>');
    buffer.writeln('<div>DISTRICT: <b>$district</b></div>');
    buffer.writeln('<div>REGION: <b>$region</b></div>');
    buffer.writeln('<div>MONTH: <b>$month</b></div>');
    buffer.writeln('<div>YEAR: <b>$year</b></div>');
    buffer.writeln('</div>');

    buffer.writeln('<table><thead><tr>');
    buffer.writeln('<th style="width:3%">SN</th><th style="width:7%">Date</th><th style="width:10%">Community</th><th style="width:7%">Topic Codes</th>');
    buffer.writeln('<th style="width:4%">Adv</th><th style="width:4%">Edu</th><th style="width:8%">Partners</th>');
    buffer.writeln('<th>Grp</th><th>Rad</th><th>1-1</th><th>Dra</th><th>CIC</th><th>Vid</th><th>TV</th><th>Dig</th><th>Van</th><th>Oth</th>');
    buffer.writeln('<th>Prt</th><th>Gme</th><th>Aud</th><th>Vid</th><th>Mod</th><th>Oth</th>');
    buffer.writeln('<th>Preg</th><th>Nurs</th><th>PWD</th>');
    buffer.writeln('</tr></thead><tbody>');

    if (sessions.isEmpty) {
      buffer.writeln('<tr><td colspan="26" style="padding:15px; color:#666;">No health promotion sessions recorded for this period.</td></tr>');
    } else {
      for (int i = 0; i < sessions.length; i++) {
        final s = sessions[i];
        final sn = i + 1;
        final ch = s.channel;
        final mats = s.materials;

        buffer.writeln('<tr>');
        buffer.writeln('<td>$sn</td>');
        buffer.writeln('<td>${s.actualDate}</td>');
        buffer.writeln('<td class="left">${s.communityDisplay ?? ''}</td>');
        buffer.writeln('<td>${s.topicCodes.join(', ')}</td>');
        buffer.writeln('<td>${s.sessionType == 'advocacy' ? '✓' : ''}</td>');
        buffer.writeln('<td>${s.sessionType == 'health_education' ? '✓' : ''}</td>');
        buffer.writeln('<td class="left">${s.partnerNames.join(', ')}</td>');

        // Channels (10)
        buffer.writeln('<td>${ch == 'group_meetings' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'radio' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'one_on_one' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'drama_role_play' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'community_information_centre' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'video_show' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'television' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'social_media_digital' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'public_address_mobile_van' ? '✓' : ''}</td>');
        buffer.writeln('<td>${ch == 'other' ? '✓' : ''}</td>');

        // Materials (6)
        buffer.writeln('<td>${mats.contains('print') ? '✓' : ''}</td>');
        buffer.writeln('<td>${mats.contains('games') ? '✓' : ''}</td>');
        buffer.writeln('<td>${mats.contains('audio') ? '✓' : ''}</td>');
        buffer.writeln('<td>${mats.contains('video') ? '✓' : ''}</td>');
        buffer.writeln('<td>${mats.contains('models') ? '✓' : ''}</td>');
        buffer.writeln('<td>${mats.contains('other') ? '✓' : ''}</td>');

        // Target (Pregnant, Nursing, PWD)
        buffer.writeln('<td>${s.attendance.pregnantWomen > 0 ? s.attendance.pregnantWomen : ''}</td>');
        buffer.writeln('<td>${s.attendance.nursingMothers > 0 ? s.attendance.nursingMothers : ''}</td>');
        buffer.writeln('<td>${s.attendance.personsWithDisability.total > 0 ? s.attendance.personsWithDisability.total : ''}</td>');
        buffer.writeln('</tr>');
      }
    }
    buffer.writeln('</tbody></table></section>');

    // --- Spread 2: Page 2/2 ---
    buffer.writeln('<section class="page">');
    buffer.writeln('<h1>HEALTH WORKER REGISTER FOR HEALTH PROMOTION ACTIVITIES — SPREAD 2/2</h1>');
    buffer.writeln('<div class="meta">');
    buffer.writeln('<div>NAME OF HEALTH FACILITY: <b>$facilityName</b></div>');
    buffer.writeln('<div>SUB-DISTRICT: <b>$subdistrict</b></div>');
    buffer.writeln('<div>DISTRICT: <b>$district</b></div>');
    buffer.writeln('<div>REGION: <b>$region</b></div>');
    buffer.writeln('<div>MONTH: <b>$month</b></div>');
    buffer.writeln('<div>YEAR: <b>$year</b></div>');
    buffer.writeln('</div>');

    buffer.writeln('<table><thead><tr>');
    buffer.writeln('<th style="width:3%">SN</th>');
    buffer.writeln('<th>Ldr M</th><th>Ldr F</th><th>Oth M</th><th>Oth F</th><th>Cat M</th><th>Cat F</th>');
    buffer.writeln('<th>5-9 M</th><th>5-9 F</th><th>10-19 M</th><th>10-19 F</th><th>20-59 M</th><th>20-59 F</th><th>60+ M</th><th>60+ F</th><th>Age M</th><th>Age F</th>');
    buffer.writeln('<th>Sch</th><th>Ctr</th><th>CWC</th><th>Chu</th><th>Mos</th><th>Hom</th><th>Mkt</th><th>Oth</th>');
    buffer.writeln('<th>sCWC</th><th>OPD</th><th>RCH</th><th>Oth</th>');
    buffer.writeln('</tr></thead><tbody>');

    if (sessions.isEmpty) {
      buffer.writeln('<tr><td colspan="29" style="padding:15px; color:#666;">No health promotion sessions recorded for this period.</td></tr>');
    } else {
      for (int i = 0; i < sessions.length; i++) {
        final s = sessions[i];
        final sn = i + 1;
        final a = s.attendance;
        final v = s.venue;

        final catM = a.opinionLeaders.male + a.others.male + a.personsWithDisability.male;
        final catF = a.opinionLeaders.female + a.others.female + a.personsWithDisability.female + a.pregnantWomen + a.nursingMothers;
        final ageM = a.children5To9.male + a.adolescents10To19.male + a.adults20To59.male + a.aged60Plus.male;
        final ageF = a.children5To9.female + a.adolescents10To19.female + a.adults20To59.female + a.aged60Plus.female;

        buffer.writeln('<tr>');
        buffer.writeln('<td>$sn</td>');
        buffer.writeln('<td>${a.opinionLeaders.male > 0 ? a.opinionLeaders.male : ''}</td>');
        buffer.writeln('<td>${a.opinionLeaders.female > 0 ? a.opinionLeaders.female : ''}</td>');
        buffer.writeln('<td>${a.others.male > 0 ? a.others.male : ''}</td>');
        buffer.writeln('<td>${a.others.female > 0 ? a.others.female : ''}</td>');
        buffer.writeln('<td>${catM > 0 ? catM : ''}</td>');
        buffer.writeln('<td>${catF > 0 ? catF : ''}</td>');

        // Age/Sex
        buffer.writeln('<td>${a.children5To9.male > 0 ? a.children5To9.male : ''}</td>');
        buffer.writeln('<td>${a.children5To9.female > 0 ? a.children5To9.female : ''}</td>');
        buffer.writeln('<td>${a.adolescents10To19.male > 0 ? a.adolescents10To19.male : ''}</td>');
        buffer.writeln('<td>${a.adolescents10To19.female > 0 ? a.adolescents10To19.female : ''}</td>');
        buffer.writeln('<td>${a.adults20To59.male > 0 ? a.adults20To59.male : ''}</td>');
        buffer.writeln('<td>${a.adults20To59.female > 0 ? a.adults20To59.female : ''}</td>');
        buffer.writeln('<td>${a.aged60Plus.male > 0 ? a.aged60Plus.male : ''}</td>');
        buffer.writeln('<td>${a.aged60Plus.female > 0 ? a.aged60Plus.female : ''}</td>');
        buffer.writeln('<td>${ageM > 0 ? ageM : ''}</td>');
        buffer.writeln('<td>${ageF > 0 ? ageF : ''}</td>');

        // Community venues
        final isComm = v.level == 'community';
        buffer.writeln('<td>${isComm && v.venue == 'school' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isComm && v.venue == 'community_centre' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isComm && v.venue == 'outreach_cwc' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isComm && v.venue == 'church' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isComm && v.venue == 'mosque' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isComm && v.venue == 'home' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isComm && v.venue == 'market' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isComm && v.venue == 'other' ? '✓' : ''}</td>');

        // Facility venues
        final isFac = v.level == 'health_facility';
        buffer.writeln('<td>${isFac && v.venue == 'static_cwc' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isFac && v.venue == 'opd' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isFac && v.venue == 'rch_anc_fp_pnc' ? '✓' : ''}</td>');
        buffer.writeln('<td>${isFac && v.venue == 'other' ? '✓' : ''}</td>');
        buffer.writeln('</tr>');
      }
    }
    buffer.writeln('</tbody></table></section>');
    buffer.writeln('</body></html>');

    return buffer.toString();
  }
}

/// In-App Register View showing mobile-friendly list of sessions + print view modal
class HealthPromotionRegisterView extends StatefulWidget {
  final List<HealthPromotionSession> sessions;
  final Map<String, String> facilitySnapshot;
  final String reportingMonth; // YYYY-MM
  final VoidCallback onRecordNewSession;

  const HealthPromotionRegisterView({
    super.key,
    required this.sessions,
    required this.facilitySnapshot,
    required this.reportingMonth,
    required this.onRecordNewSession,
  });

  @override
  State<HealthPromotionRegisterView> createState() =>
      _HealthPromotionRegisterViewState();
}

class _HealthPromotionRegisterViewState
    extends State<HealthPromotionRegisterView> {
  void _openPrintPreview() {
    final parts = widget.reportingMonth.split('-');
    final year = parts[0];
    final month = parts.length > 1 ? parts[1] : '';

    final html = HealthPromotionRegisterHtmlBuilder.build(
      facilitySnapshot: widget.facilitySnapshot,
      month: month,
      year: year,
      sessions: widget.sessions,
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Health Worker Register Preview (HTML)'),
        content: SizedBox(
          width: 600,
          height: 400,
          child: SingleChildScrollView(
            child: SelectableText(html),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.campaign_outlined, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text(
                'No health promotion sessions recorded yet.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Record completed community sessions, talks, or home-visit health education.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Record Health Promotion Session'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF4511E),
                  foregroundColor: Colors.white,
                ),
                onPressed: widget.onRecordNewSession,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${widget.sessions.length} Recorded Session(s)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.print, size: 18),
                label: const Text('Print Official Register'),
                onPressed: _openPrintPreview,
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: widget.sessions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final s = widget.sessions[idx];
              final isAdv = s.sessionType == 'advocacy';
              final isLinkedHome = s.isLinkedToHomeVisit;

              return Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isAdv
                                      ? const Color(0xFFEFF6FF)
                                      : const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: isAdv
                                        ? const Color(0xFF93C5FD)
                                        : const Color(0xFF86EFAC),
                                  ),
                                ),
                                child: Text(
                                  isAdv ? 'ADVOCACY' : 'HEALTH EDUCATION',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isAdv
                                        ? const Color(0xFF1D4ED8)
                                        : const Color(0xFF15803D),
                                  ),
                                ),
                              ),
                              if (isLinkedHome) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'HOME VISIT LINKED',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            s.actualDate,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Community: ${s.communityDisplay ?? "N/A"}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Topics: ${s.topicCodes.map((c) => '$c (${HealthPromotionSourceCatalog.findByCode(c)?.registerLabel ?? c})').join(', ')}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[800]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Channel: ${HealthPromotionSession.channelLabel(s.channel)} | Venue: ${HealthPromotionSession.venueLabel(s.venue.venue)} (${s.venue.level})',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Participants: ${s.attendance.totalParticipants} (${s.attendance.effectiveMaleTotal} M / ${s.attendance.effectiveFemaleTotal} F)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          if (s.attendance.children0To4.total > 0)
                            Text(
                              'Under-5: ${s.attendance.children0To4.total}',
                              style: TextStyle(fontSize: 11, color: Colors.blue[700]),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

