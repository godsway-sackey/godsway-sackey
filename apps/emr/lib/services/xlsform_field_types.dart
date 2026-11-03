import '../data/models.dart';

/// Type catalog covers common XLSForm survey, metadata, structural and
/// extension types. Listing a type does NOT imply this app has its native widget.
extension XlsFormFieldType on FieldType {
  String get displayName => switch (this) {
    FieldType.text => 'Text',
    FieldType.number => 'Number (legacy decimal)',
    FieldType.date => 'Date',
    FieldType.boolean => 'Yes / No (legacy)',
    FieldType.select => 'Select one',
    FieldType.integer => 'Integer',
    FieldType.decimal => 'Decimal',
    FieldType.range => 'Range',
    FieldType.selectMultiple => 'Select multiple',
    FieldType.rank => 'Rank choices',
    FieldType.note => 'Note / read-only text',
    FieldType.geopoint => 'Geopoint',
    FieldType.geotrace => 'Geotrace',
    FieldType.geoshape => 'Geoshape',
    FieldType.time => 'Time',
    FieldType.dateTime => 'Date & time',
    FieldType.image => 'Image / signature',
    FieldType.audio => 'Audio',
    FieldType.backgroundAudio => 'Background audio',
    FieldType.video => 'Video',
    FieldType.file => 'File',
    FieldType.barcode => 'Barcode',
    FieldType.calculate => 'Calculate',
    FieldType.acknowledge => 'Acknowledge',
    FieldType.hidden => 'Hidden',
    FieldType.xmlExternal => 'XML external',
    FieldType.selectOneFromFile => 'Select one from file',
    FieldType.selectMultipleFromFile => 'Select multiple from file',
    FieldType.trigger => 'Trigger',
    FieldType.beginGroup => 'Begin group',
    FieldType.endGroup => 'End group',
    FieldType.beginRepeat => 'Begin repeat',
    FieldType.endRepeat => 'End repeat',
    FieldType.start => 'Start timestamp',
    FieldType.end => 'End timestamp',
    FieldType.today => 'Today metadata',
    FieldType.deviceId => 'Device ID metadata',
    FieldType.username => 'Username metadata',
    FieldType.email => 'Email metadata',
    FieldType.phoneNumber => 'Phone number metadata',
    FieldType.audit => 'Audit metadata',
    FieldType.percentage => 'Percentage (Kobo extension)',
    FieldType.selectOneExternal => 'Select one (external)',
    FieldType.selectMultipleExternal => 'Select multiple (external)',
    FieldType.osm => 'OpenStreetMap feature',
    FieldType.subscriberId => 'Subscriber metadata',
    FieldType.simSerial => 'SIM serial metadata',
    FieldType.serverAudit => 'Server audit metadata',
    FieldType.lastSaved => 'Last-saved metadata',
    FieldType.customXlsForm => 'Other XLSForm type (schema only)',
  };

  String get xlsformType => switch (this) {
    FieldType.number || FieldType.decimal => 'decimal',
    FieldType.boolean || FieldType.acknowledge => 'acknowledge',
    FieldType.select => 'select_one',
    FieldType.selectMultiple => 'select_multiple',
    FieldType.dateTime => 'dateTime',
    FieldType.backgroundAudio => 'background-audio',
    FieldType.xmlExternal => 'xml-external',
    FieldType.selectOneFromFile => 'select_one_from_file',
    FieldType.selectMultipleFromFile => 'select_multiple_from_file',
    FieldType.beginGroup => 'begin_group',
    FieldType.endGroup => 'end_group',
    FieldType.beginRepeat => 'begin_repeat',
    FieldType.endRepeat => 'end_repeat',
    FieldType.deviceId => 'deviceid',
    FieldType.phoneNumber => 'phonenumber',
    FieldType.integer => 'integer',
    FieldType.selectOneExternal => 'select_one_external',
    FieldType.selectMultipleExternal => 'select_multiple_external',
    FieldType.subscriberId => 'subscriberid',
    FieldType.simSerial => 'simserial',
    FieldType.serverAudit => 'server-audit',
    FieldType.lastSaved => 'last-saved',
    FieldType.customXlsForm => 'custom',
    _ => name.toLowerCase(),
  };

  bool get needsOptions => switch (this) {
    FieldType.select || FieldType.selectMultiple || FieldType.rank => true,
    _ => false,
  };

  /// Types supported for a local in-memory register entry. Other types may be
  /// represented in an XLSForm schema but are not silently rendered as text.
  bool get entrySupported => switch (this) {
    FieldType.text || FieldType.number || FieldType.date ||
    FieldType.boolean || FieldType.select || FieldType.integer ||
    FieldType.decimal || FieldType.selectMultiple || FieldType.note ||
    FieldType.time || FieldType.dateTime || FieldType.acknowledge ||
    FieldType.percentage => true,
    _ => false,
  };

  static FieldType parse(String raw) {
    final token = raw.trim().toLowerCase().split(RegExp(r'\s+')).first;
    return switch (token) {
      'number' || 'num' => FieldType.number,
      'bool' || 'boolean' || 'yesno' => FieldType.boolean,
      'select' || 'select_one' => FieldType.select,
      'select_multiple' => FieldType.selectMultiple,
      'select_one_from_file' => FieldType.selectOneFromFile,
      'select_multiple_from_file' => FieldType.selectMultipleFromFile,
      'datetime' => FieldType.dateTime,
      'background-audio' || 'backgroundaudio' => FieldType.backgroundAudio,
      'xml-external' || 'xmlexternal' => FieldType.xmlExternal,
      'begin_group' => FieldType.beginGroup,
      'end_group' => FieldType.endGroup,
      'begin_repeat' => FieldType.beginRepeat,
      'end_repeat' => FieldType.endRepeat,
      'deviceid' => FieldType.deviceId,
      'phonenumber' => FieldType.phoneNumber,
      'select_one_external' => FieldType.selectOneExternal,
      'select_multiple_external' => FieldType.selectMultipleExternal,
      'subscriberid' => FieldType.subscriberId,
      'simserial' => FieldType.simSerial,
      'server-audit' => FieldType.serverAudit,
      'last-saved' => FieldType.lastSaved,
      _ => FieldType.values.firstWhere(
          (value) => value.name.toLowerCase() == token,
          orElse: () => FieldType.customXlsForm,
        ),
    };
  }
}
