import 'package:rooster/data/app_version.dart';
import 'package:rooster/model/app_models.dart';
import 'package:rooster/util/app_helper.dart';
// ignore: depend_on_referenced_packages
import 'package:collection/collection.dart';

class AppData {
  AppData._() {
    _initialize();
  }

  static final instance = AppData._();

  void _initialize() {}

  /// these contains the current active values
  RunMode runMode = appRunModus;

  double screenWidth = 600.0; //assume
  double screenHeight = 600.0; //assume
  double shortestSide = 600; //assume
  String trainerId = "";

  DateTime _activeDate = DateTime.now().copyWith(day: 1);
  DateTime lastFinalSpreadDate = DateTime(2026, 1, 1);
  DateTime lastMonth = DateTime(
          DateTime.now().year, DateTime.now().month + 3, DateTime.now().day)
      .copyWith(day: 1);
  DateTime firstSpreadDate =
      DateTime.now().subtract(const Duration(days: 90)).copyWith(day: 1);

  int stackIndex = 0;
  List<String> trainingItems = [];
  late MetaPlanRankValues planRankValues;
  late SpecialDays specialDays;

  // this is set in the start_page when you click on the showSpreadsheet, or next/prev month
  SpreadSheet _spreadSheet = SpreadSheet(year: 2026, month: 1);
  SpreadSheet _originalSpreadSheet =
      SpreadSheet(year: 2026, month: 1); // to obtain the diffs

  List<TrainingGroup> trainingGroups = [];
  // this is the list of all training groups, that are active in a given period
  // for example, a month may start with normal training and halfway the summer period starts
  List<ActiveTrainingGroup> activeTrainingGroups = [];

  String lastSnackbarMsg = '';

  FutureAvailables futureAvailables = FutureAvailables.empty();

  SpreadSheet getSpreadsheet() {
    return _spreadSheet;
  }

  SpreadSheet getOriginalpreadsheet() {
    return _originalSpreadSheet;
  }

  bool isSpreadsheetDirty() {
    return AppData.instance.getSpreadsheet() !=
        AppData.instance.getOriginalpreadsheet();
  }

  DateTime getSpreadsheetDate() {
    return DateTime(getSpreadsheet().year, getSpreadsheet().month, 1);
  }

  void setSpreadsheet(SpreadSheet spreadSheet) {
    _spreadSheet = spreadSheet.clone();

    DateTime spreadsheetDate = getSpreadsheetDate();
    DateTime useDate = spreadsheetDate.copyWith(day: 2);
    if (useDate.isBefore(DateTime.now().copyWith(day: 1))) {
      _spreadSheet.status = SpreadsheetStatus.old;
    }

    _originalSpreadSheet = spreadSheet.clone();
  }

  void updateSpreadsheet(SpreadSheet updatedSpreadSheet) {
    _spreadSheet = updatedSpreadSheet.clone();
    if (_spreadSheet != getOriginalpreadsheet()) {
      _spreadSheet.status = SpreadsheetStatus.dirty;
    }
  }

  TrainerData _trainerData = TrainerData.empty();
  List<TrainerData> _allTrainerData = [];

  TrainerData getTrainerData() {
    return _trainerData;
  }

  void setTrainerData(TrainerData trainerData) {
    _setTrainerData(trainerData);
  }

  List<TrainerData> getAllTrainerData() {
    return _allTrainerData;
  }

  void setAllTrainerData(List<TrainerData> allTrainerDataList) {
    _allTrainerData = allTrainerDataList;
    for (TrainerData trainerData in _allTrainerData) {
      Trainer trainer = trainerData.trainer;
      trainer.availableData = trainerData.trainerSchemas.trainerAvailableList
          .map((availableData) => availableData.clone())
          .toList();
    }
  }

  TrainerData getTrainerDataForTrainer(Trainer trainer) {
    TrainerData? trainerData =
        getAllTrainerData().firstWhereOrNull((e) => e.trainer == trainer);

    return trainerData ?? TrainerData.empty();
  }

  List<Trainer> getAllTrainers() {
    List<Trainer> result = [];
    for (TrainerData trainerData in _allTrainerData) {
      result.add(trainerData.trainer);
    }
    return result;
  }

  Trainer getTrainer() {
    return _trainerData.trainer;
  }

  void setTrainer(Trainer trainer) {
    _trainerData.trainer = trainer;
  }

  List<DateTime> _activeDates = [];

  // ---
  void setActiveDate(DateTime date) {
    DateTime useDate = DateTime(date.year, date.month, 1);
    _activeDate = useDate;
    List<DateTime> allDates = AppHelper.instance.getDaysInBetween(useDate);
    _activeDates = allDates
        .where((e) =>
            e.weekday == DateTime.tuesday ||
            e.weekday == DateTime.thursday ||
            e.weekday == DateTime.saturday ||
            e.weekday == DateTime.sunday)
        .toList();
  }

  DateTime getActiveDate() {
    return _activeDate;
  }

  List<DateTime> getActiveDates() {
    return _activeDates;
  }

  int getActiveMonth() {
    return _activeDate.month;
  }

  int getActiveYear() {
    return _activeDate.year;
  }

  ///
  String getActiveMonthAsString() {
    return maanden[getActiveMonth() - 1];
  }

  //--- update the trainer preference value
  void updateTrainerPref(String paramName, int newValue) {
    Map<String, dynamic> map = _trainerData.trainer.toMap();
    map[paramName] = newValue;
    _trainerData.trainer = Trainer.fromMap(map);
  }

  bool isTrainerForGroup(Trainer trainer, String groupName) {
    return trainer.getPrefValue(paramName: groupName) > 0;
  }

  // return the ExcludePeriod for this year
  SpecialPeriod getSummerPeriod() {
    return specialDays.summerPeriod;
  }

  void _setTrainerData(TrainerData trainerData) {
    _trainerData = trainerData;
  }

  //----------------------------------------------
  List<AvailableData> cloneAvailableDataList() {
    List<AvailableData> fromList =
        AppData.instance.getTrainerData().trainerSchemas.trainerAvailableList;
    List<AvailableData> result = [];
    for (AvailableData availableData in fromList) {
      result.add(availableData.clone());
    }
    return result;
  }

  //-------------------------------------------------------
  List<String> maanden = [
    'Januari',
    'Februari',
    'Maart',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Augustus',
    'September',
    'Oktober',
    'November',
    'December'
  ];

  //---------- private --------------
}
