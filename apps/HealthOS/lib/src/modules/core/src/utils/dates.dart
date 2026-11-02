String formatGhanaDate(DateTime value)=>'${value.day.toString().padLeft(2,'0')}-${value.month.toString().padLeft(2,'0')}-${value.year}';
DateTime? parseGhanaDate(String value){final m=RegExp(r'^(\d{2})-(\d{2})-(\d{4})$').firstMatch(value.trim());if(m==null)return null;final d=DateTime.tryParse('${m[3]}-${m[2]}-${m[1]}');return d?.day==int.parse(m[1]!)&&d?.month==int.parse(m[2]!)?d:null;}
