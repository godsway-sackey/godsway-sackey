import 'country_profile.dart';
import 'profiles/base_profile.dart';
import 'profiles/ghana_profile.dart';

/// Registry of country profiles enabling dynamic runtime lookup by ISO country code.
class CountryProfileRegistry {
  static final Map<String, CountryProfile> _profiles = {
    'XX': BaseCountryProfile(),
    'GH': GhanaCountryProfile(),
  };

  static void register(CountryProfile profile) {
    _profiles[profile.countryCode.toUpperCase()] = profile;
  }

  static CountryProfile get(String? countryCode) {
    if (countryCode == null) return _profiles['XX']!;
    return _profiles[countryCode.toUpperCase()] ?? _profiles['XX']!;
  }
}
