import 'fp_models.dart';
import 'fp_classification_engine.dart';

/// Aggregates and compiles GHS Family Planning registers and monthly reports.
class FpReportingEngine {
  /// Compiles the FP Client Register projection for a facility and calendar year.
  static List<FpClientRegisterRow> compileClientRegister({
    required List<FpClientEnrollment> enrollments,
    required List<FpServiceContact> contacts,
    required int reportYear,
  }) {
    final rows = <FpClientRegisterRow>[];

    // Group contacts by enrollmentId
    final contactsByEnrollment = <String, List<FpServiceContact>>{};
    for (final contact in contacts) {
      if (contact.enrollmentId != null) {
        contactsByEnrollment.putIfAbsent(contact.enrollmentId!, () => []).add(contact);
      }
    }

    for (final enrollment in enrollments) {
      final clientContacts = contactsByEnrollment[enrollment.enrollmentId] ?? [];

      // Filter contacts for the reporting year
      final yearContacts = clientContacts.where((c) {
        try {
          return DateTime.parse(c.localServiceDate).year == reportYear;
        } catch (_) {
          return false;
        }
      }).toList();

      // Build 12 monthly marks
      final janMarks = <FpMonthMark>[];
      final febMarks = <FpMonthMark>[];
      final marMarks = <FpMonthMark>[];
      final aprMarks = <FpMonthMark>[];
      final mayMarks = <FpMonthMark>[];
      final junMarks = <FpMonthMark>[];
      final julMarks = <FpMonthMark>[];
      final augMarks = <FpMonthMark>[];
      final sepMarks = <FpMonthMark>[];
      final octMarks = <FpMonthMark>[];
      final novMarks = <FpMonthMark>[];
      final decMarks = <FpMonthMark>[];

      for (final contact in yearContacts) {
        try {
          final dt = DateTime.parse(contact.localServiceDate);
          String notation = '';
          if (contact.methodEvents.isNotEmpty) {
            final ev = contact.methodEvents.first;
            notation = ev.action == 'removed'
                ? 'Rem (${ev.methodCode.display})'
                : ev.methodCode.display;
          } else if (contact.actualCommodityIssues.isNotEmpty) {
            notation = contact.actualCommodityIssues.first.catalogItemId;
          } else {
            notation = 'Rev';
          }

          final mark = FpMonthMark(
            date: contact.localServiceDate,
            contactId: contact.contactId,
            notation: notation,
          );

          switch (dt.month) {
            case 1:
              janMarks.add(mark);
              break;
            case 2:
              febMarks.add(mark);
              break;
            case 3:
              marMarks.add(mark);
              break;
            case 4:
              aprMarks.add(mark);
              break;
            case 5:
              mayMarks.add(mark);
              break;
            case 6:
              junMarks.add(mark);
              break;
            case 7:
              julMarks.add(mark);
              break;
            case 8:
              augMarks.add(mark);
              break;
            case 9:
              sepMarks.add(mark);
              break;
            case 10:
              octMarks.add(mark);
              break;
            case 11:
              novMarks.add(mark);
              break;
            case 12:
              decMarks.add(mark);
              break;
          }
        } catch (_) {}
      }

      final monthlyMarks = FpMonthlyMarks(
        jan: janMarks,
        feb: febMarks,
        mar: marMarks,
        apr: aprMarks,
        may: mayMarks,
        jun: junMarks,
        jul: julMarks,
        aug: augMarks,
        sep: sepMarks,
        oct: octMarks,
        nov: novMarks,
        dec: decMarks,
      );

      final p = enrollment.patientSnapshot;
      final isNewAcceptor = enrollment.fpHistory.firstEverAttestation == 'confirmed_first_ever';

      rows.add(FpClientRegisterRow(
        enrollmentId: enrollment.enrollmentId,
        patientId: enrollment.patientId,
        firstRegisteredAt: enrollment.firstRegistrationDate,
        fpRegistrationNumber: enrollment.fpRegistrationNumber,
        nhisNumber: p.nhisNumber ?? 'N/A',
        clientName: p.displayName,
        address: p.address ?? '',
        phone: p.phoneE164 ?? p.phoneOriginal ?? '',
        newAcceptorYn: isNewAcceptor ? 'Y' : 'N',
        lastMethodUsed: enrollment.fpHistory.lastMethodUsed?.display ?? 'None',
        currentMethod: enrollment.fpHistory.currentMethod?.display ?? 'N/A',
        postpartumFp: enrollment.fpHistory.postpartumFpAtRegistration == true ? 'Y' : 'N',
        education: p.education?.display ?? 'N/A',
        maritalStatus: p.maritalStatus ?? 'N/A',
        ageYears: p.ageYearsAtRegistration ?? 0,
        parity: p.parity,
        dateOfRemoval: enrollment.dateOfMethodRemoval,
        sourceOfFpInfo: p.sourceOfFpInformation ?? '',
        remarks: enrollment.remarks,
        monthlyMarks: monthlyMarks,
      ));
    }

    return rows;
  }

  /// Compiles the FP Daily Logbook projection from service contacts.
  static List<FpDailyLogbookRow> compileDailyLogbook({
    required List<FpServiceContact> contacts,
    required Map<String, FpClientEnrollment> enrollmentsById,
    String? filterDate,
    int? filterMonth,
    int? filterYear,
  }) {
    final rows = <FpDailyLogbookRow>[];

    for (final contact in contacts) {
      if (filterDate != null && contact.localServiceDate != filterDate) continue;

      if (filterYear != null || filterMonth != null) {
        try {
          final dt = DateTime.parse(contact.localServiceDate);
          if (filterYear != null && dt.year != filterYear) continue;
          if (filterMonth != null && dt.month != filterMonth) continue;
        } catch (_) {
          continue;
        }
      }

      final enrollment = contact.enrollmentId != null ? enrollmentsById[contact.enrollmentId!] : null;
      final regNo = enrollment?.fpRegistrationNumber ?? (contact.enrollmentId == null ? 'Counselled (Unenrolled)' : 'FP-Pending');
      final nhis = enrollment?.patientSnapshot.nhisNumber ?? 'N/A';

      // Status classification label
      String statusLabel = 'Visit';
      final cType = FpClassificationType.fromCode(contact.sourceClassification);
      switch (cType) {
        case FpClassificationType.newAcceptorFirstEver:
          statusLabel = '1st Ever';
          break;
        case FpClassificationType.continuingAcceptorWithCommodities:
        case FpClassificationType.continuingAcceptorWithoutCommodities:
          statusLabel = 'Continuing';
          break;
        case FpClassificationType.counsellingOnly:
          statusLabel = 'Counselled Only';
          break;
        case FpClassificationType.fpVisitWithCommodities:
        case FpClassificationType.fpVisitWithoutCommodities:
          statusLabel = 'Visit';
          break;
        case FpClassificationType.unresolved:
          statusLabel = 'Unresolved';
          break;
      }

      // Commodity quantities
      final commodityMap = <String, double>{};
      for (final issue in contact.actualCommodityIssues) {
        final rowId = FpClassificationEngine.mapMethodToFormBCommodity(issue.catalogItemId);
        commodityMap[rowId] = (commodityMap[rowId] ?? 0) + issue.quantityActuallyIssued;
      }

      // Services provided
      final services = <String>[];
      for (final ev in contact.methodEvents) {
        services.add('${ev.action}: ${ev.methodCode.display}');
      }
      if (contact.counsellingProvided && !services.contains('Counselling')) {
        services.add('Counselling');
      }

      rows.add(FpDailyLogbookRow(
        contactId: contact.contactId,
        date: contact.localServiceDate,
        clientRegNo: regNo,
        nhisNumber: nhis,
        clientName: enrollment?.patientSnapshot.displayName,
        maleInvolvement: contact.maleInvolvement ?? false,
        age: contact.ageYearsAtContact,
        statusClassification: statusLabel,
        commodityQuantities: commodityMap,
        servicesProvided: services,
        review: contact.followUpDate ?? '',
        remarks: contact.remarks,
        providerInitials: contact.providerInitials ?? contact.workerId,
      ));
    }

    // Sort descending by date
    rows.sort((a, b) => b.date.compareTo(a.date));
    return rows;
  }

  /// Compiles Form B Page 1 (Commodity Returns).
  static List<FormBPage1Row> compileFormBPage1({
    required List<FpServiceContact> monthContacts,
    Map<String, double> openingBalances = const {},
    Map<String, double> receiptsGhs = const {},
    Map<String, double> receiptsOther = const {},
    Map<String, double> lossesExpired = const {},
    Map<String, double> unitPrices = const {},
  }) {
    // Sum issued quantities by commodity row id
    final issuedGhsMap = <String, double>{};
    final issuedOtherMap = <String, double>{};

    for (final contact in monthContacts) {
      for (final issue in contact.actualCommodityIssues) {
        if (!issue.wasDispensed) continue;
        final rowId = FpClassificationEngine.mapMethodToFormBCommodity(issue.catalogItemId);
        if (issue.issueSource == 'other') {
          issuedOtherMap[rowId] = (issuedOtherMap[rowId] ?? 0) + issue.quantityActuallyIssued;
        } else {
          issuedGhsMap[rowId] = (issuedGhsMap[rowId] ?? 0) + issue.quantityActuallyIssued;
        }
      }
    }

    final rows = <FormBPage1Row>[];
    for (final rowId in FpCommodityRow.allFormBRows) {
      final beg = openingBalances[rowId] ?? 0.0;
      final recGhs = receiptsGhs[rowId] ?? 0.0;
      final recOther = receiptsOther[rowId] ?? 0.0;
      final totRec = recGhs + recOther;

      final issGhs = issuedGhsMap[rowId] ?? 0.0;
      final issOther = issuedOtherMap[rowId] ?? 0.0;
      final totIss = issGhs + issOther;

      final loss = lossesExpired[rowId] ?? 0.0;
      final ending = beg + totRec - totIss - loss;

      final price = unitPrices[rowId] ?? 0.0;
      final collected = issGhs * price;
      final retained = collected * 0.50; // 50% GHS source policy

      rows.add(FormBPage1Row(
        commodityRowId: rowId,
        commodityLabel: FpCommodityRow.getLabel(rowId),
        beginningBalance: beg,
        receivedGhs: recGhs,
        receivedOtherSources: recOther,
        totalReceived: totRec,
        issuedGhs: issGhs,
        issuedOtherSources: issOther,
        totalIssued: totIss,
        lostDemonstrationExpired: loss,
        endingBalance: ending < 0 ? 0 : ending,
        unitPriceCedis: price,
        cedisCollected: collected,
        cedisRetained: retained,
      ));
    }

    return rows;
  }

  /// Compiles Form B Page 2 (Client Types by Method and Age + Marital / Counselling).
  static FormBPage2Result compileFormBPage2({
    required List<FpServiceContact> monthContacts,
  }) {
    final methodRowsMap = <String, _MutableMethodCounts>{};
    for (final rowId in FpCommodityRow.allFormBRows) {
      methodRowsMap[rowId] = _MutableMethodCounts(rowId);
    }

    final maritalAgeMap = <FpAgeBand, _MutableMaritalCounts>{};
    for (final band in FpAgeBand.values) {
      maritalAgeMap[band] = _MutableMaritalCounts(band);
    }

    for (final contact in monthContacts) {
      final age = contact.ageYearsAtContact;
      final ageBand = FpAgeBand.fromAge(age);
      final cType = FpClassificationType.fromCode(contact.sourceClassification);

      // Counselling-only contacts
      if (cType == FpClassificationType.counsellingOnly) {
        maritalAgeMap[ageBand]!.counselledOnly++;
        continue;
      }

      // Marital status tracking
      final mStatus = FpClassificationEngine.normalizeMaritalStatus(contact.maritalStatusAtContact);
      switch (mStatus) {
        case 'never_married':
          maritalAgeMap[ageBand]!.neverMarried++;
          break;
        case 'married':
          maritalAgeMap[ageBand]!.married++;
          break;
        case 'cohabiting':
          maritalAgeMap[ageBand]!.cohabiting++;
          break;
        case 'divorced':
          maritalAgeMap[ageBand]!.divorced++;
          break;
        case 'widowed':
          maritalAgeMap[ageBand]!.widowed++;
          break;
        default:
          maritalAgeMap[ageBand]!.neverMarried++;
      }

      // Method attribution
      String? primaryCommodityRowId;
      if (contact.actualCommodityIssues.isNotEmpty) {
        primaryCommodityRowId = FpClassificationEngine.mapMethodToFormBCommodity(
          contact.actualCommodityIssues.first.catalogItemId,
        );
      } else if (contact.methodEvents.isNotEmpty) {
        primaryCommodityRowId = FpClassificationEngine.mapMethodToFormBCommodity(
          contact.methodEvents.first.methodCode.code,
        );
      }

      if (primaryCommodityRowId != null && methodRowsMap.containsKey(primaryCommodityRowId)) {
        final counts = methodRowsMap[primaryCommodityRowId]!;
        if (cType == FpClassificationType.newAcceptorFirstEver) {
          counts.newAcceptors = counts.newAcceptors.addAge(age);
        } else if (cType == FpClassificationType.continuingAcceptorWithCommodities ||
            cType == FpClassificationType.continuingAcceptorWithoutCommodities) {
          counts.continuingAcceptors = counts.continuingAcceptors.addAge(age);
        } else if (cType == FpClassificationType.fpVisitWithCommodities ||
            cType == FpClassificationType.fpVisitWithoutCommodities) {
          counts.visits = counts.visits.addAge(age);
        }
      }
    }

    final methodRows = FpCommodityRow.allFormBRows.map((rowId) {
      final mutable = methodRowsMap[rowId]!;
      return FormBPage2MethodRow(
        commodityRowId: rowId,
        commodityLabel: FpCommodityRow.getLabel(rowId),
        newAcceptors: mutable.newAcceptors,
        continuingAcceptors: mutable.continuingAcceptors,
        visits: mutable.visits,
      );
    }).toList();

    final maritalRows = FpAgeBand.values.map((band) {
      final mutable = maritalAgeMap[band]!;
      return FormBPage2MaritalRow(
        ageBand: band,
        neverMarried: mutable.neverMarried,
        married: mutable.married,
        cohabiting: mutable.cohabiting,
        divorced: mutable.divorced,
        widowed: mutable.widowed,
        counselledOnly: mutable.counselledOnly,
      );
    }).toList();

    return FormBPage2Result(
      methodRows: methodRows,
      maritalRows: maritalRows,
    );
  }

  /// Compiles Form B2 Monthly Family Planning Services Statistics (A-P methods + Other Statistics).
  static List<FormB2Row> compileFormB2({
    required List<FpServiceContact> monthContacts,
  }) {
    final methodCounts = <String, _MutableB2Counts>{};
    for (final rowId in FpFormB2Row.allServiceMethods) {
      methodCounts[rowId] = _MutableB2Counts(rowId, FpFormB2Row.getLabel(rowId), 'service_method');
    }

    final otherCounts = <String, _MutableB2Counts>{};
    for (final rowId in FpFormB2Row.allOtherStatistics) {
      otherCounts[rowId] = _MutableB2Counts(rowId, FpFormB2Row.getLabel(rowId), 'other_statistics');
    }

    for (final contact in monthContacts) {
      final cType = FpClassificationType.fromCode(contact.sourceClassification);
      final isFirstEver = cType == FpClassificationType.newAcceptorFirstEver;
      final isContinuing = cType == FpClassificationType.continuingAcceptorWithCommodities ||
          cType == FpClassificationType.continuingAcceptorWithoutCommodities;

      // Check method events for procedures and methods
      for (final ev in contact.methodEvents) {
        final codeLower = ev.methodCode.code.toLowerCase();
        final action = ev.action;

        // Check for Removals
        if (action == 'removed') {
          if (codeLower.contains('iud') || codeLower.contains('copper') || codeLower.contains('lng')) {
            if (isFirstEver) {
              otherCounts[FpFormB2Row.otherIudRemovals]!.firstEver++;
            } else {
              otherCounts[FpFormB2Row.otherIudRemovals]!.continuing++;
            }
          } else if (codeLower.contains('implant') || codeLower.contains('jadelle') || codeLower.contains('sino')) {
            if (isFirstEver) {
              otherCounts[FpFormB2Row.otherImplantsRemovals]!.firstEver++;
            } else {
              otherCounts[FpFormB2Row.otherImplantsRemovals]!.continuing++;
            }
          }
        }

        // Check for BTL variations
        if (codeLower.contains('interval_btl') || (codeLower.contains('btl') && contact.postpartumFp != true)) {
          if (isFirstEver) {
            otherCounts[FpFormB2Row.otherIntervalBtl]!.firstEver++;
          } else {
            otherCounts[FpFormB2Row.otherIntervalBtl]!.continuing++;
          }
        } else if (codeLower.contains('postpartum_btl') || (codeLower.contains('btl') && contact.postpartumFp == true)) {
          if (isFirstEver) {
            otherCounts[FpFormB2Row.otherPostpartumBtl]!.firstEver++;
          } else {
            otherCounts[FpFormB2Row.otherPostpartumBtl]!.continuing++;
          }
        }
      }

      // Method counts for service methods A through P
      String? b2RowId;
      if (contact.actualCommodityIssues.isNotEmpty) {
        b2RowId = FpClassificationEngine.mapMethodToFormB2Row(contact.actualCommodityIssues.first.catalogItemId);
      } else if (contact.methodEvents.isNotEmpty) {
        b2RowId = FpClassificationEngine.mapMethodToFormB2Row(contact.methodEvents.first.methodCode.code);
      }

      if (b2RowId != null && methodCounts.containsKey(b2RowId)) {
        if (isFirstEver) {
          methodCounts[b2RowId]!.firstEver++;
        } else if (isContinuing) {
          methodCounts[b2RowId]!.continuing++;
        }
      }
    }

    final results = <FormB2Row>[];
    for (final rowId in FpFormB2Row.allServiceMethods) {
      final c = methodCounts[rowId]!;
      results.add(FormB2Row(
        rowId: c.rowId,
        label: c.label,
        category: c.category,
        firstEver: c.firstEver,
        continuing: c.continuing,
      ));
    }
    for (final rowId in FpFormB2Row.allOtherStatistics) {
      final c = otherCounts[rowId]!;
      results.add(FormB2Row(
        rowId: c.rowId,
        label: c.label,
        category: c.category,
        firstEver: c.firstEver,
        continuing: c.continuing,
      ));
    }

    return results;
  }
}

class FormBPage2Result {
  final List<FormBPage2MethodRow> methodRows;
  final List<FormBPage2MaritalRow> maritalRows;

  const FormBPage2Result({
    required this.methodRows,
    required this.maritalRows,
  });
}

class _MutableMethodCounts {
  final String rowId;
  FpAgeCounts newAcceptors = const FpAgeCounts();
  FpAgeCounts continuingAcceptors = const FpAgeCounts();
  FpAgeCounts visits = const FpAgeCounts();

  _MutableMethodCounts(this.rowId);
}

class _MutableMaritalCounts {
  final FpAgeBand band;
  int neverMarried = 0;
  int married = 0;
  int cohabiting = 0;
  int divorced = 0;
  int widowed = 0;
  int counselledOnly = 0;

  _MutableMaritalCounts(this.band);
}

class _MutableB2Counts {
  final String rowId;
  final String label;
  final String category;
  int firstEver = 0;
  int continuing = 0;

  _MutableB2Counts(this.rowId, this.label, this.category);
}

