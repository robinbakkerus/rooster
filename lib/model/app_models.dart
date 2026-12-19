import 'dart:convert';

// ignore: depend_on_referenced_packages
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/util/app_constants.dart';
import 'package:rooster/util/app_helper.dart';

//------------------ enum ----------------------

enum LogAction {
  saveSchema,
  modifySchema,
  modifySettings,
  saveSpreadsheet,
  finalizeSpreadsheet,
  modifyTrainerField;
}

/// Note see the build() command in StartPage, where the index of the page is used to show the correct page!
enum PageEnum {
  splashPage(0),
  askAccessCode(1),
  editSchema(2),
  trainerSettings(3),
  spreadSheet(4),
  progess(5),
  availability(6),
  scheduledCount(7),
  helpPage(8),
  adminPage(9),
  errorPage(10),
  supervisorPage(11);

  const PageEnum(this.code);
  final int code;
}

enum RunMode {
  prod,
  acc,
  dev;
}

enum SpreadsheetStatus {
  old,
  underConstruction,
  active,
  opened;
}

enum TrainingGroupType {
  regular,
  special; //zamo, summer, starters

  String toMap() {
    return name;
  }

  factory TrainingGroupType.fromMap(String type) {
    switch (type) {
      case 'regular':
        return TrainingGroupType.regular;
      case 'special':
        return TrainingGroupType.special;
      default:
        return TrainingGroupType.regular;
    }
  }
}

///-----------------------------------------
class TrainerPref {
  final String paramName;
  int value;

  TrainerPref({
    required this.paramName,
    required this.value,
  });

  TrainerPref clone() {
    return TrainerPref(
      paramName: paramName,
      value: value,
    );
  }

  TrainerPref copyWith({
    String? paramName,
    int? value,
  }) {
    return TrainerPref(
      paramName: paramName ?? this.paramName,
      value: value ?? this.value,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'paramName': paramName,
      'value': value,
    };
  }

  factory TrainerPref.fromMap(Map<String, dynamic> map) {
    return TrainerPref(
      paramName: map['paramName'],
      value: map['value'],
    );
  }

  @override
  String toString() => 'TrainerPref(paramName: $paramName, value: $value)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is TrainerPref &&
        other.paramName == paramName &&
        other.value == value;
  }

  @override
  int get hashCode => paramName.hashCode ^ value.hashCode;
}

///------------------------------------------

class Trainer {
  String accessCode;
  final String originalAccessCode;
  final String pk; // this is also the firestore dbs ID
  final String fullname;
  String email;
  String originalEmail;
  List<TrainerPref> prefValues = [];
  final String roles;
  List<AvailableData> availableData = [];

  Trainer({
    required this.accessCode,
    required this.originalAccessCode,
    required this.pk,
    required this.fullname,
    required this.email,
    required this.originalEmail,
    required this.prefValues,
    required this.roles,
    required this.availableData,
  });

  Trainer clone() {
    return Trainer(
        accessCode: accessCode,
        originalAccessCode: originalAccessCode,
        pk: pk,
        fullname: fullname,
        email: email,
        originalEmail: originalEmail,
        prefValues: prefValues.map((e) => e.clone()).toList(),
        roles: roles,
        availableData: availableData.map((e) => e.clone()).toList());
  }

  Trainer copyWith({
    String? accessCode,
    String? originalAccessCode,
    String? pk,
    String? fullname,
    String? email,
    String? originalEmail,
    List<TrainerPref>? prefValues,
    String? roles,
    List<AvailableData>? availableData,
  }) {
    return Trainer(
        accessCode: accessCode ?? this.accessCode,
        originalAccessCode: originalAccessCode ?? this.originalAccessCode,
        pk: pk ?? this.pk,
        fullname: fullname ?? this.fullname,
        email: email ?? this.email,
        originalEmail: originalEmail ?? this.originalEmail,
        prefValues:
            prefValues ?? this.prefValues.map((e) => e.copyWith()).toList(),
        roles: roles ?? this.roles,
        availableData:
            availableData ?? this.availableData.map((e) => e.clone()).toList());
  }

  Map<String, dynamic> toMap() {
    return {
      'accessCode': accessCode,
      'originalAccessCode': originalAccessCode,
      'pk': pk,
      'fullname': fullname,
      'email': email,
      'originalEmail': originalEmail,
      'prefValues': prefValues.map((x) => x.toMap()).toList(),
      'roles': roles,
      //we dont store the trainerSchemas in the db, because they are stored in a separate collection
    };
  }

  factory Trainer.fromMap(Map<String, dynamic> map) {
    return Trainer(
        accessCode: map['accessCode'],
        originalAccessCode: map['originalAccessCode'],
        pk: map['pk'],
        fullname: map['fullname'],
        email: map['email'],
        originalEmail: map['originalEmail'],
        prefValues: List<TrainerPref>.from(
            map['prefValues']?.map((x) => TrainerPref.fromMap(x))),
        roles: map['roles'],
        availableData: []);
  }

  String toJson() => json.encode(toMap());
  factory Trainer.fromJson(String source) =>
      Trainer.fromMap(json.decode(source));

  @override
  String toString() {
    return 'Trainer(pk: $pk, fullname: $fullname, accessCode: $accessCode, orgCode: $originalAccessCode email: $email, originalEmail: $originalEmail,prefs: $prefValues, roles: $roles)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Trainer &&
        other.accessCode == accessCode &&
        other.originalAccessCode == originalAccessCode &&
        other.pk == pk &&
        other.fullname == fullname &&
        other.email == email &&
        other.originalEmail == originalEmail &&
        listEquals(other.prefValues, prefValues) &&
        other.roles == roles;
  }

  @override
  int get hashCode {
    return accessCode.hashCode ^
        originalAccessCode.hashCode ^
        pk.hashCode ^
        fullname.hashCode ^
        email.hashCode ^
        originalEmail.hashCode ^
        prefValues.hashCode ^
        roles.hashCode;
  }

  /// ---- extra methods -------------
  factory Trainer.empty() {
    return Trainer(
        accessCode: '',
        originalAccessCode: '',
        pk: '',
        fullname: '',
        email: '',
        originalEmail: '',
        prefValues: [],
        roles: '',
        availableData: []);
  }

  //--- not generated
  bool isEmpty() {
    return pk.isEmpty;
  }

  String firstName() {
    List<String> tokens = fullname.split(' ');
    if (tokens.isNotEmpty) {
      return tokens[0];
    } else {
      return fullname;
    }
  }

  bool isSupervisor() {
    return roles.contains(RegExp('S'));
  }

  bool isAdmin() {
    return roles.contains(RegExp('A'));
  }

  /// Returns the preference value for a given parameter name.
  int getPrefValue({required String paramName}) {
    for (TrainerPref pref in prefValues) {
      if (pref.paramName.toLowerCase() == paramName.toLowerCase()) {
        return pref.value;
      }
    }
    return -1;
  }

  /// Returns the preference value for a given weekday.
  int getDayPrefValue({required int weekday}) {
    int result = -1;

    for (TrainerPref pref in prefValues) {
      String weekDayStr = AppHelper.instance
          .weekDayStringFromWeekday(
              weekday: weekday, locale: AppConstants().localNL)
          .toLowerCase();
      if (pref.paramName == weekDayStr) {
        return pref.value;
      }
    }
    return result;
  }

  /// Sets the preference value for a given parameter name.
  void setPrefValue(String paramName, int value) {
    for (TrainerPref pref in prefValues) {
      if (pref.paramName == paramName) {
        pref.value = value;
        return;
      }
    }

    prefValues.add(TrainerPref(paramName: paramName, value: value));
  }

  /// Returns the maximum training count value from preferences.
  int getMaxTrainingCountValue() {
    for (TrainerPref pref in prefValues) {
      if (pref.paramName.toLowerCase() ==
          AppConstants().maxTrainingCountPref.toLowerCase()) {
        return pref.value;
      }
    }
    return AppConstants().maxTrainingCountDefault;
  }

  /// Return available value (0,1,2) for a given date and group
  int getAvailableAt({required DateTime date, required String groupName}) {
    int prefDayValue = _getAvailablePrefValueForWeekday(date: date);
    int prefGroupValue = _getAvailablePrefValueForGroup(groupName: groupName);
    int schemaValue = _getAvailableSchemaValue(date: date);
    List<int> values = [prefDayValue, prefGroupValue, schemaValue];
    if (values.contains(0)) {
      return 0;
    } else if (values.contains(2)) {
      return 2;
    } else {
      return 1;
    }
  }

  /// Returns the reason why a trainer is not available.
  String getNotAvailableReason(
      {required DateTime date, required String groupName}) {
    int prefDayValue = _getAvailablePrefValueForWeekday(date: date);
    int prefGroupValue = _getAvailablePrefValueForGroup(groupName: groupName);
    int schemaValue = _getAvailableSchemaValue(date: date);

    if (schemaValue != 1) {
      return schemaValue == 0
          ? NotAvailableReason.schemaNotAvailable.reason
          : NotAvailableReason.schemaOnlyIfNeeded.reason;
    } else if (prefDayValue != 1) {
      return NotAvailableReason.prefDay.reason;
    } else if (prefGroupValue != 1) {
      return NotAvailableReason.prefGroep.reason;
    } else {
      return '';
    }
  }

  int _getAvailableSchemaValue({required DateTime date}) {
    int result = 1;
    for (AvailableData available in availableData) {
      if (available.day == date.day) {
        result = available.value;
        break;
      }
    }
    return result;
  }

  int _getAvailablePrefValueForGroup({required String groupName}) {
    if (groupName.isEmpty || groupName == '*') {
      return 1;
    }

    int result = 0;
    for (TrainerPref pref in prefValues) {
      if (pref.paramName.toLowerCase() == groupName.toLowerCase()) {
        result = pref.value;
      }
    }

    return result;
  }

  int _getAvailablePrefValueForWeekday({required DateTime date}) {
    int result = 0;
    String weekDayStr = AppHelper.instance
        .weekDayStringFromWeekday(
            weekday: date.weekday, locale: AppConstants().localNL)
        .toLowerCase();
    for (TrainerPref pref in prefValues) {
      if (pref.paramName.toLowerCase() == weekDayStr.toLowerCase()) {
        result = pref.value;
      }
    }

    return result;
  }
}

/// ----- TrainerSchemas ------------------------------
///

class TrainerSchema {
  final String id;
  final String trainerPk;
  final int year;
  final int month;
  List<AvailableData> trainerAvailableList = [];
  bool? isNew = true;
  DateTime? created;
  DateTime? modified;

  bool isEmpty() {
    return id.isEmpty || trainerAvailableList.isEmpty;
  }

  TrainerSchema({
    required this.id,
    required this.trainerPk,
    required this.year,
    required this.month,
    required this.trainerAvailableList,
    this.isNew,
    this.created,
    this.modified,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trainerPk': trainerPk,
      'year': year,
      'month': month,
      'availabilities': trainerAvailableList.map((x) => x.toMap()).toList(),
      'isNew': isNew,
      'created': created?.millisecondsSinceEpoch,
      'modified': modified?.millisecondsSinceEpoch,
    };
  }

  factory TrainerSchema.fromMap(Map<String, dynamic> map) {
    return TrainerSchema(
        id: map['id'],
        trainerPk: map['trainerPk'],
        year: map['year'],
        month: map['month'],
        trainerAvailableList: AppHelper.instance
            .mapAvailableDataFromJsonList(jsonList: map['availabilities']),
        isNew: map['isNew'],
        created: AppHelper.instance.parseDateTime(map['created']),
        modified: AppHelper.instance.parseDateTime(map['modified']));
  }

  TrainerSchema clone() {
    return TrainerSchema(
      id: id,
      trainerPk: trainerPk,
      year: year,
      month: month,
      trainerAvailableList: trainerAvailableList
          .map((available) =>
              AvailableData(day: available.day, value: available.value))
          .toList(),
      isNew: isNew,
      created: created,
      modified: modified,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is TrainerSchema && other.id == id;
  }

  @override
  int get hashCode {
    return id.hashCode;
  }

  factory TrainerSchema.empty() {
    return TrainerSchema(
        id: '',
        trainerPk: '',
        year: 2025,
        month: 1,
        trainerAvailableList: [],
        isNew: true,
        modified: null);
  }

  factory TrainerSchema.ofTrainer({required Trainer trainer}) {
    String id = AppHelper.instance.buildTrainerSchemaId(trainer);
    return TrainerSchema(
        id: id,
        trainerPk: trainer.pk,
        year: AppData.instance.getActiveYear(),
        month: AppData.instance.getActiveMonth(),
        trainerAvailableList: [],
        isNew: true,
        modified: null,
        created: DateTime.now());
  }

  @override
  String toString() {
    return 'TrainerSchema(id: $id, trainerPk: $trainerPk, year: $year, month: $month, isNew: $isNew, created: $created, modified: $modified)';
  }

  String toJson() => json.encode(toMap());
  factory TrainerSchema.fromJson(String source) =>
      TrainerSchema.fromMap(json.decode(source));
}

///-------------
class AvailableData {
  final int day;
  int value = 0;

  AvailableData({required this.day, this.value = 0});

  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'value': value,
    };
  }

  AvailableData clone({
    int? day,
    int? value,
  }) {
    return AvailableData(
      day: day ?? this.day,
      value: value ?? this.value,
    );
  }

  factory AvailableData.fromMap(Map<String, dynamic> map) {
    return AvailableData(
      day: map['day'],
      value: map['value'],
    );
  }

  String toJson() => json.encode(toMap());

  factory AvailableData.fromJson(String source) =>
      AvailableData.fromMap(json.decode(source));

  @override
  String toString() => 'AvailableData(day: $day, value: $value)';
}

///----------

class TrainerData {
  Trainer trainer = Trainer.empty();
  TrainerSchema trainerSchemas = TrainerSchema.empty();

  bool isEmpty() {
    return trainer.accessCode.isEmpty || trainerSchemas.isEmpty();
  }

  TrainerData clone() {
    final result = TrainerData();
    result.trainer = trainer.clone();
    result.trainerSchemas = trainerSchemas.clone();
    return result;
  }

  factory TrainerData.empty() {
    return TrainerData();
  }

  TrainerData();
}

///---------------------------

class TrainerAvailableCounts {
  final DateTime date;

  TrainerAvailableCounts({required this.date}) {
    available = [];
    availableBnye = [];
    ifNeeded = [];
    ifNeededBnye = [];
    notAvailable = [];
    notAvailableBnye = [];
  }

  List<Trainer> available = [];
  List<Trainer> availableBnye = []; //but not yet entered
  List<Trainer> ifNeeded = [];
  List<Trainer> ifNeededBnye = [];
  List<Trainer> notAvailable = [];
  List<Trainer> notAvailableBnye = [];

  TrainerAvailableCounts clone() {
    final result = TrainerAvailableCounts(date: date);
    result.available = available.map((trainer) => trainer.clone()).toList();
    result.availableBnye =
        availableBnye.map((trainer) => trainer.clone()).toList();
    result.ifNeeded = ifNeeded.map((trainer) => trainer.clone()).toList();
    result.ifNeededBnye =
        ifNeededBnye.map((trainer) => trainer.clone()).toList();
    result.notAvailable =
        notAvailable.map((trainer) => trainer.clone()).toList();
    result.notAvailableBnye =
        notAvailableBnye.map((trainer) => trainer.clone()).toList();
    return result;
  }

  List<Trainer> getAllTrainers() {
    List<Trainer> result = [];
    result.addAll(available);
    result.addAll(availableBnye);
    result.addAll(ifNeeded);
    result.addAll(ifNeededBnye);
    return result;
  }

  @override
  String toString() {
    String s = 'AvailableCounts: day = ${date.day} '
        'a = ${_listToString(available, availableBnye)} ifn = ${_listToString(ifNeeded, ifNeededBnye)} na = ${_listToString(notAvailable, notAvailableBnye)}';
    return s;
  }

  String _listToString(List<Trainer> trainers, List<Trainer> trainersBnye) {
    String result = '';
    for (Trainer trainer in trainers) {
      result += '${trainer.firstName()}, ';
    }
    for (Trainer trainer in trainersBnye) {
      result += '${trainer.firstName()}, ';
    }
    return result;
  }
}

///------------------------------------------
///this container class is used to store the available trainers for a given date, and the counts of available,
///if needed, and not available trainers for that date.
class TrainerAvailable {
  DateTime date;
  List<TrainerAvailableCounts> counts =
      []; // the number corresponds with the nummber of trainingroups

  TrainerAvailable({required this.date, required int groupCount}) {
    for (int i = 0; i < groupCount; i++) {
      counts.add(TrainerAvailableCounts(date: date));
    }
  }

  @override
  String toString() {
    return 'Available(date: $date, counts: $counts)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is TrainerAvailable && other.date == date;
  }

  @override
  int get hashCode {
    return date.hashCode;
  }
}

///-------- PlanRankValues

class MetaPlanRankValues {
  List<PlanRankStartValue> startValues = [];

  MetaPlanRankValues({
    required this.startValues,
  });

  Map<String, dynamic> toMap() {
    return {
      'startValues': startValues.map((x) => x.toMap()).toList(),
    };
  }

  factory MetaPlanRankValues.fromMap(Map<String, dynamic> map) {
    return MetaPlanRankValues(
      startValues: List<PlanRankStartValue>.from(
          map['startValues']?.map((x) => PlanRankStartValue.fromMap(x))),
    );
  }

  @override
  String toString() {
    return 'PlanRankValues(startValues: $startValues)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MetaPlanRankValues &&
        listEquals(other.startValues, startValues);
  }

  @override
  int get hashCode {
    return startValues.hashCode;
  }

  MetaPlanRankValues copyWith({
    List<PlanRankStartValue>? startValues,
  }) {
    return MetaPlanRankValues(
      startValues: startValues ?? this.startValues,
    );
  }
}

///------------ PlanRankStartValue
class PlanRankStartValue {
  final String trainerPk;
  final int value;

  PlanRankStartValue({
    required this.trainerPk,
    required this.value,
  });

  Map<String, dynamic> toMap() {
    return {
      'trainerPk': trainerPk,
      'value': value,
    };
  }

  factory PlanRankStartValue.fromMap(Map<String, dynamic> map) {
    return PlanRankStartValue(
      trainerPk: map['trainerPk'],
      value: map['value'],
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is PlanRankStartValue &&
        other.trainerPk == trainerPk &&
        other.value == value;
  }

  @override
  int get hashCode => trainerPk.hashCode ^ value.hashCode;
}

///------- Spreadsheet

class SpreadSheet {
  int year = 2025;
  int month = 1;
  SpreadsheetStatus status = SpreadsheetStatus.underConstruction;
  List<SheetRow> rows = [];
  bool isSaved = true;

  void addRow(SheetRow row) {
    rows.add(row);
  }

  SpreadSheet({
    required this.year,
    required this.month,
  });

  SpreadSheet clone() {
    SpreadSheet result = SpreadSheet(year: year, month: month);
    result.status = status;
    for (SheetRow row in rows) {
      result.rows.add(row.clone());
    }
    result.isSaved = isSaved;
    return result;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is SpreadSheet &&
        other.year == year &&
        other.month == month &&
        other.status == status &&
        listEquals(other.rows, rows);
  }

  @override
  int get hashCode {
    return year.hashCode ^ month.hashCode ^ status.hashCode ^ rows.hashCode;
  }

  @override
  String toString() {
    return 'SpreadSheet(year: $year, month: $month, isFinal: $status, rows: $rows)';
  }
}

//----------------------
class SheetRow {
  final int rowIndex;
  final DateTime date;
  String trainingText = '';
  bool isExtraRow = false;
  List<RowCell> rowCells = [];

  SheetRow({
    required this.rowIndex,
    required this.date,
    required this.isExtraRow,
  });

  Trainer getTrainerByGroupIndex(int groupIndex) {
    if (rowCells.isNotEmpty) {
      return rowCells[groupIndex].getTrainer();
    } else {
      return Trainer.empty();
    }
  }

  SheetRow clone() {
    SheetRow result =
        SheetRow(rowIndex: rowIndex, date: date, isExtraRow: isExtraRow);
    result.trainingText = trainingText;
    for (RowCell cell in rowCells) {
      result.rowCells.add(cell.clone());
    }
    return result;
  }

  @override
  String toString() {
    return 'SheetRow(rowIndex: $rowIndex, date: $date, trainingText: $trainingText, isExtraRow: $isExtraRow, rowCells: $rowCells)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is SheetRow &&
        other.rowIndex == rowIndex &&
        other.date == date &&
        other.trainingText == trainingText &&
        other.isExtraRow == isExtraRow &&
        listEquals(other.rowCells, rowCells);
  }

  @override
  int get hashCode {
    return rowIndex.hashCode ^
        date.hashCode ^
        trainingText.hashCode ^
        isExtraRow.hashCode ^
        rowCells.hashCode;
  }
}

///------------ RowCell -------

class RowCell {
  final int rowIndex;
  final int colIndex;
  TrainerAvailableCounts availableCounts =
      TrainerAvailableCounts(date: DateTime.now());
  List<TrainerPlanningRank> trainerRanks = [];
  Trainer _trainer = Trainer.empty();
  String text = '';

  RowCell({required this.rowIndex, required this.colIndex});

  void setTrainer(Trainer trainer) {
    _trainer = trainer;
    text = trainer.firstName();
  }

  Trainer getTrainer() => _trainer;

  RowCell clone() {
    RowCell result = RowCell(rowIndex: rowIndex, colIndex: colIndex);
    result.setTrainer(getTrainer());
    result.text = text;
    result.availableCounts = availableCounts.clone();
    result.trainerRanks = trainerRanks; // and this one
    return result;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is RowCell &&
        other.rowIndex == rowIndex &&
        other.colIndex == colIndex &&
        other.text == text;
  }

  @override
  int get hashCode {
    return rowIndex.hashCode ^ colIndex.hashCode ^ text.hashCode;
  }

  @override
  String toString() {
    return 'RowCell(rowIndex: $rowIndex, colIndex: $colIndex, ranks: $trainerRanks, text: $text)';
  }
}

//--------------

class TrainerPlanningRank {
  final Trainer trainer;
  int rank = 100;
  TrainerPlanningRank({
    required this.trainer,
    required this.rank,
  });

  @override
  String toString() {
    return 'TW( ${trainer.firstName()}=$rank';
  }
}

///-------------------------------

class FsSpreadsheet {
  int year = 2025;
  int month = 1;
  List<FsSpreadsheetRow> rows = [];
  bool isFinal = false;
  FsSpreadsheet({
    required this.year,
    required this.month,
    required this.rows,
    required this.isFinal,
  });

  String getID() {
    return '${year}_$month';
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'year': year,
      'month': month,
      'rows': rows.map((x) => x.toMap()).toList(),
      'isFinal': isFinal,
    };
  }

  factory FsSpreadsheet.fromMap(Map<String, dynamic> map) {
    return FsSpreadsheet(
      year: map['year'] as int,
      month: map['month'] as int,
      rows: List<FsSpreadsheetRow>.from(
        (map['rows'] as List<dynamic>).map<FsSpreadsheetRow>(
          (x) => FsSpreadsheetRow.fromMap(x),
        ),
      ),
      isFinal: map['isFinal'] as bool,
    );
  }

  @override
  String toString() => 'FsSpreadsheet(year: $year, month: $month, rows: $rows)';

  @override
  bool operator ==(covariant FsSpreadsheet other) {
    if (identical(this, other)) return true;

    return other.year == year &&
        other.month == month &&
        listEquals(other.rows, rows);
  }

  @override
  int get hashCode => year.hashCode ^ month.hashCode ^ rows.hashCode;
}

//------------------------------------------------
class FsSpreadsheetRow {
  DateTime date = DateTime.now();
  int get day => date.day;
  String trainingText = '';
  bool isExtraRow = false;
  List<String> rowCells = [];
  FsSpreadsheetRow({
    required this.date,
    required this.trainingText,
    required this.isExtraRow,
    required this.rowCells,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'date': date.millisecondsSinceEpoch,
      'day': day,
      'trainingText': trainingText,
      'isExtraRow': isExtraRow,
      'rowCells': rowCells,
    };
  }

  factory FsSpreadsheetRow.fromMap(Map<String, dynamic> map) {
    return FsSpreadsheetRow(
        date: DateTime.fromMillisecondsSinceEpoch(map['date']),
        trainingText: map['trainingText'] as String,
        isExtraRow: map['isExtraRow'] as bool,
        rowCells: List<String>.from(
          (map['rowCells'] as List<dynamic>),
        ));
  }

  @override
  String toString() =>
      'FsSpreadsheetRow(day: $day, trainingText: $trainingText, isExtraRow: $isExtraRow, rowCells: $rowCells)';

  @override
  bool operator ==(covariant FsSpreadsheetRow other) {
    if (identical(this, other)) return true;

    return other.trainingText == trainingText &&
        other.isExtraRow == isExtraRow &&
        listEquals(other.rowCells, rowCells);
  }

  @override
  int get hashCode =>
      trainingText.hashCode ^ isExtraRow.hashCode ^ rowCells.hashCode;
}

///-----------------------------

class SpreedsheetDiff {
  DateTime date;
  String column;
  String oldValue;
  String newValue;

  SpreedsheetDiff({
    required this.date,
    required this.column,
    required this.oldValue,
    required this.newValue,
  });
}

///-------------------------------

class TrainingGroup {
  final String name;
  final String description;
  final TrainingGroupType type;
  List<int> trainingDays = []; // take into account weekdays
  String defaultTrainingText;
  //-- these are set by AppController
  SpecialPeriod? _summerPeriod;
  DateTime? _startDate;
  DateTime? _endDate;

  TrainingGroup({
    required this.name,
    required this.description,
    required this.type,
    required this.trainingDays,
    required this.defaultTrainingText,
  });

  DateTime getStartDate() {
    return _startDate ?? DateTime(2025, 1, 1);
  }

  void setStartDate(DateTime date) {
    _startDate = date;
  }

  DateTime getEndDate() {
    return _endDate ?? DateTime(2099, 1, 1);
  }

  void setEndDate(DateTime date) {
    _endDate = date;
  }

  SpecialPeriod getSummerPeriod() {
    return _summerPeriod ??
        SpecialPeriod(fromDate: DateTime.now(), toDate: DateTime.now());
  }

  void setSummerPeriod(SpecialPeriod summerPeriod) {
    _summerPeriod = summerPeriod;
  }

  TrainingGroup copyWith({
    String? name,
    String? description,
    TrainingGroupType? type,
    List<int>? trainingDays,
    String? defaultTrainingText,
  }) {
    return TrainingGroup(
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      trainingDays: trainingDays ?? this.trainingDays,
      defaultTrainingText: defaultTrainingText ?? this.defaultTrainingText,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'type': type.toMap(),
      'trainingDays': trainingDays,
      'defaultTrainingText': defaultTrainingText,
    };
  }

  factory TrainingGroup.fromMap(Map<String, dynamic> map) {
    return TrainingGroup(
      name: map['name'],
      description: map['description'],
      type: TrainingGroupType.fromMap(map['type']),
      trainingDays: List<int>.from(map['trainingDays']),
      defaultTrainingText: map['defaultTrainingText'],
    );
  }
  String toJson() => json.encode(toMap());
  factory TrainingGroup.fromJson(String source) =>
      TrainingGroup.fromMap(json.decode(source));

  @override
  String toString() {
    return 'TrainingGroup(name: $name, description: $description, startDate: ${getStartDate()}, endDate: ${getEndDate()}, type: $type, trainingDays: $trainingDays, defaultTrainingText: $defaultTrainingText)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is TrainingGroup &&
        other.name == name &&
        other.description == description &&
        other.type == type &&
        listEquals(other.trainingDays, trainingDays) &&
        other.defaultTrainingText == defaultTrainingText;
  }

  @override
  int get hashCode {
    return name.hashCode ^
        description.hashCode ^
        type.hashCode ^
        trainingDays.hashCode ^
        defaultTrainingText.hashCode;
  }
}

///-----------------------------
class SpecialPeriod {
  final DateTime fromDate;
  final DateTime toDate;
  SpecialPeriod({
    required this.fromDate,
    required this.toDate,
  });

  bool isValid() {
    return fromDate != toDate;
  }

  SpecialPeriod clone() {
    return SpecialPeriod(
      fromDate: fromDate,
      toDate: toDate,
    );
  }

  SpecialPeriod copyWith({
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    return SpecialPeriod(
      fromDate: fromDate ?? this.fromDate,
      toDate: toDate ?? this.toDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fromDate': fromDate.millisecondsSinceEpoch,
      'toDate': toDate.millisecondsSinceEpoch,
    };
  }

  factory SpecialPeriod.fromMap(Map<String, dynamic> map) {
    return SpecialPeriod(
      fromDate: AppHelper.instance.parseDateTime(map['fromDate'])!,
      toDate: AppHelper.instance.parseDateTime(map['toDate'])!,
    );
  }

  factory SpecialPeriod.empty() {
    return SpecialPeriod(
        fromDate: DateTime(2025, 1, 1), toDate: DateTime(2025, 1, 1));
  }

  bool isEmpty() {
    return fromDate == toDate;
  }

  @override
  String toString() => 'SummerPeriod(fromDate: $fromDate, toDate: $toDate)';
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is SpecialPeriod &&
        other.fromDate == fromDate &&
        other.toDate == toDate;
  }

  @override
  int get hashCode => fromDate.hashCode ^ toDate.hashCode;
}

///--------------------------------
class SpecialDay {
  final DateTime dateTime;
  final String description;

  SpecialDay({
    required this.dateTime,
    required this.description,
  });
  SpecialDay copyWith({
    DateTime? dateTime,
    String? description,
  }) {
    return SpecialDay(
      dateTime: dateTime ?? this.dateTime,
      description: description ?? this.description,
    );
  }

  SpecialDay clone() {
    return SpecialDay(
      dateTime: dateTime,
      description: description,
    );
  }

  factory SpecialDay.empty() {
    return SpecialDay(dateTime: DateTime(2000, 1, 1), description: '');
  }

  bool isValid() {
    return dateTime.year > 2023 && description.isNotEmpty;
  }

  Map<String, dynamic> toMap() {
    return {
      'dateTime': dateTime.millisecondsSinceEpoch,
      'description': description,
    };
  }

  factory SpecialDay.fromMap(Map<String, dynamic> map) {
    return SpecialDay(
      dateTime: AppHelper.instance.parseDateTime(map['dateTime'])!,
      description: map['description'],
    );
  }
  String toJson() => json.encode(toMap());
  factory SpecialDay.fromJson(String source) =>
      SpecialDay.fromMap(json.decode(source));
  @override
  String toString() => 'ExcludeDay(data: $dateTime, description: $description)';
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is SpecialDay &&
        other.dateTime == dateTime &&
        other.description == description;
  }

  @override
  int get hashCode => dateTime.hashCode ^ description.hashCode;
}

//-----------------------------------------------------
class SpecialDays {
  final List<SpecialDay> excludeDays;
  final SpecialPeriod summerPeriod;
  final SpecialPeriod startersGroup;

  SpecialDays({
    required this.excludeDays,
    required this.summerPeriod,
    required this.startersGroup,
  });

  bool isValid() {
    SpecialDay? invalidSpecialDay =
        excludeDays.firstWhereOrNull((e) => !e.isValid());
    return summerPeriod.isValid() && invalidSpecialDay == null;
  }

  SpecialDays clone() {
    return SpecialDays(
      excludeDays: List.from(excludeDays),
      summerPeriod: summerPeriod.clone(),
      startersGroup: startersGroup.clone(),
    );
  }

  SpecialDays copyWith({
    List<SpecialDay>? excludeDays,
    SpecialPeriod? summerPeriod,
    SpecialPeriod? startersGroup,
  }) {
    return SpecialDays(
      excludeDays: excludeDays ?? this.excludeDays,
      summerPeriod: summerPeriod ?? this.summerPeriod,
      startersGroup: startersGroup ?? this.startersGroup,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'excludeDays': excludeDays.map((x) => x.toMap()).toList(),
      'summerPeriod': summerPeriod.toMap(),
      'startersGroup': startersGroup.toMap(),
    };
  }

  factory SpecialDays.fromMap(Map<String, dynamic> map) {
    return SpecialDays(
      excludeDays: List<SpecialDay>.from(
          map['excludeDays']?.map((x) => SpecialDay.fromMap(x))),
      summerPeriod: SpecialPeriod.fromMap(map['summerPeriod']),
      startersGroup: SpecialPeriod.fromMap(map['startersGroup']),
    );
  }
  String toJson() => json.encode(toMap());
  factory SpecialDays.fromJson(String source) =>
      SpecialDays.fromMap(json.decode(source));
  @override
  String toString() =>
      'SpecialDays(excludeDays: $excludeDays, summerPeriod: $summerPeriod, startersGroup: $startersGroup)';
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is SpecialDays &&
        listEquals(other.excludeDays, excludeDays) &&
        other.summerPeriod == summerPeriod &&
        other.startersGroup == startersGroup;
  }

  @override
  int get hashCode =>
      excludeDays.hashCode ^ summerPeriod.hashCode ^ startersGroup.hashCode;
}

///--------------------------------
class ActiveTrainingGroup {
  final List<String> groupNames;
  final DateTime startDate;
  DateTime? endDate;
  ActiveTrainingGroup({
    required this.groupNames,
    required this.startDate,
  });
}

///---------------------------------------------
class FutureAvailables {
  final int year;
  final int month;
  final List<FutureTrainerAvailable> trainerValues = [];
  final List<FutureAvailableValue> maxValues = [];

  FutureAvailables({required this.year, required this.month});

  factory FutureAvailables.empty() {
    return FutureAvailables(year: 0, month: 0);
  }
}

///---------------------------------------------
class FutureTrainerAvailable {
  final Trainer trainer;
  final List<FutureAvailableValue> futureValues = [];

  FutureTrainerAvailable({required this.trainer});
}

///-------------------------------------------
class FutureAvailableValue {
  final int day;
  final int value;

  FutureAvailableValue({required this.day, required this.value});
}
