import 'dart:math';
String uuidV7({DateTime? now, Random? random}) { final millis=(now??DateTime.now().toUtc()).millisecondsSinceEpoch; final r=random??Random.secure(); final b=List<int>.generate(16,(_)=>r.nextInt(256)); for(var i=0;i<6;i++){b[i]=(millis>>(8*(5-i)))&255;} b[6]=(b[6]&15)|112;b[8]=(b[8]&63)|128;final h=b.map((x)=>x.toRadixString(16).padLeft(2,'0')).join();return '${h.substring(0,8)}-${h.substring(8,12)}-${h.substring(12,16)}-${h.substring(16,20)}-${h.substring(20)}'; }
class FolderNumber { const FolderNumber(this.serial,this.year); final int serial;final int year;String get display=>'$serial/${year.toString().substring(2)}'; }
FolderNumber nextFolderNumber({required int lastSerial,required DateTime registrationDate})=>FolderNumber(lastSerial+1,registrationDate.year);
