import 'package:material_ui/material_ui.dart';
import 'package:rooster/data/app_data.dart';

enum Groep {
  pr,
  r1,
  r2,
  r3,
  zamo,
  sg,
  zomer;
}

enum NotAvailableReason {
  isAvailable('Beschikbaar'),
  schemaNotAvailable('Kan niet op die dag'),
  schemaOnlyIfNeeded('Kan alleen als nodig is'),
  prefDay('Deze dag zit NIET in voorkeur dagen'),
  prefGroep('Deze groep zit NIET in voorkeur groepen'),
  alreadyScheduled('Al ingedeeld die dag');

  const NotAvailableReason(this.reason);
  final String reason;
}

enum TrainerAvailableEnum {
  yes(1),
  no(0),
  ifNededed(2);

  const TrainerAvailableEnum(this.code);
  final int code;
}

class AppConstants {
  final Color lightYellow = const Color(0xffF4E9CA);
  final Color lightGeen = const Color(0xffE3ECE3);
  final Color lightRed = const Color(0xffF6AB94);
  final Color lightblue = const Color(0xffBFD9EE);
  final Color lightOrange = const Color(0xffF3EFE3);
  final Color orange = Colors.orange;
  final Color lonuBlauw = const Color(0xff63A7DC);
  final Color lonuExtraDag = const Color(0xfff7cd9c);
  final Color lonuSpecialeDag = const Color.fromARGB(45, 215, 167, 150);
  final Color lonuDinsDag = const Color(0xffF1F8E9);
  final Color lonuDonderDag = const Color(0xffFFFDE7);
  final Color lonuZaterDag = const Color(0xffEBE8E6);
  final Color lonuSpecialeZaterDag = const Color.fromARGB(45, 215, 167, 50);

  final double w1 = 0.1 * AppData.instance.screenWidth;
  final double w2 = 0.2 * AppData.instance.screenWidth;
  final double w12 = 0.12 * AppData.instance.screenWidth;
  final double w15 = 0.15 * AppData.instance.screenWidth;
  final double w25 = 0.25 * AppData.instance.screenWidth;
  final double w30 = 0.3 * AppData.instance.screenWidth;
  final double w40 = 0.4 * AppData.instance.screenWidth;

  final String removeExtraSpreadsheetRow = 'REMOVE EXTRA ROW';

  final String localNL = 'nl_NL';
  final String localUK = 'en_US';

  final String informTrainerSpreadsheetMayChangeText = '''
Dit schema is nog onderhanden.
Het kan nog volledig worden gewijzigd!
''';

  final String passwordPrefix = 'pwd';
  final String passwordSuffix = '!678123';

  final String maxTrainingCountPref = 'max';
  final int maxTrainingCountDefault = 10;

  //-- values to add to the rank of a trainer when he/she is scheduled for a training on a day that is not his/her preferred day.
  final int applyOnlyIfNeeded = -10;
  final int applyAlreadyScheduled = -2;
  final int applyAlreadyScheduledThisWeek = -5;
}
