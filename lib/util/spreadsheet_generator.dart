// ignore_for_file: depend_on_referenced_packages

import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/model/app_models.dart';
import 'package:rooster/repo/firestore_helper.dart';
import 'package:rooster/util/app_constants.dart';
import 'package:rooster/util/app_helper.dart';
import 'package:rooster/util/app_mixin.dart';
import 'package:rooster/util/log_helper.dart';

class SpreadsheetGenerator with AppMixin {
  SpreadSheet _spreadSheet = SpreadSheet(
      year: AppData.instance.getActiveYear(),
      month: AppData.instance.getActiveMonth());

  SpreadsheetGenerator._();

  static SpreadsheetGenerator instance = SpreadsheetGenerator._();

  //-------------
  //
  TrainerSchema getSchemaFromAllTrainerData(Trainer trainer) {
    TrainerData? trainerData = AppData.instance
        .getAllTrainerData()
        .firstWhereOrNull((e) => e.trainer.pk == trainer.pk);

    return trainerData!.trainerSchemas;
  }

  //-------------
  //
  List<Trainer> _getTrainersForGroup(String groupName) {
    List<Trainer> allTrainers = AppData.instance.getAllTrainers();
    return allTrainers
        .where((trainer) => _availableForGroep(trainer, groupName))
        .toList();
  }

  bool _availableForGroep(Trainer trainer, String groupName) {
    return trainer.getPrefValue(paramName: groupName) > 0;
  }

  //-------------------------------
  List<TrainerAvailable> generateAvailableTrainersCounts() {
    List<TrainerAvailable> result = [];

    for (int i = 0; i < AppData.instance.getActiveDates().length; i++) {
      DateTime date = AppData.instance.getActiveDates()[i];
      result.add(_genAvailableCountsForDate(date));
    }

    return result;
  }

  //------------------------------------------
  SpreadSheet generateSpreadsheet(DateTime dateTime) {
    _spreadSheet = SpreadSheet(
        year: AppData.instance.getActiveYear(),
        month: AppData.instance.getActiveMonth());

    try {
      _doGenerateSpreadsheet(dateTime);
    } catch (ex, stackTrace) {
      FirestoreHelper.instance.handleError(ex, stackTrace);
    }

    return _spreadSheet;
  }

  void _doGenerateSpreadsheet(DateTime dateTime) {
    // first fill the spreadsheet with available trainer data
    List<SheetRow> sheetRows = _generateSheetRows();
    _spreadSheet.rows = sheetRows;

    // next find the best trainer, first we skip zamo
    for (int rowNr = 0; rowNr < _spreadSheet.rows.length; rowNr++) {
      DateTime date = _spreadSheet.rows[rowNr].date;

      List<String> groupNames =
          SpreadsheetGenerator.instance.getGroupNames(date);
      for (String groupName in groupNames) {
        if (!_skipForGroupname(date, groupName) &&
            !AppHelper.instance.isDateExcluded(date)) {
          _findSuitableTrainer(rowNr: rowNr, groupName: groupName, date: date);
        }
      }
    }

    _postProcessSpreadsheet();
  }

  //----------------
  bool _skipForGroupname(DateTime date, String groupName) {
    TrainingGroup? trainingGroup =
        AppHelper.instance.getTrainingGroupByName(groupName);
    if (trainingGroup == null) {
      return true;
    } else {
      return !trainingGroup.trainingDays.contains(date.weekday);
    }
  }

  //----------------
  FsSpreadsheet mapFsSpreadsheetFrom(SpreadSheet spreadSheet) {
    List<FsSpreadsheetRow> fsRows = [];
    for (SheetRow sheetRow in spreadSheet.rows) {
      fsRows.add(_mapFromRow(sheetRow));
    }

    // this will be overwritten if the [make Final] button is pressed.
    bool isFinal = AppData.instance.getOriginalpreadsheet().status ==
            SpreadsheetStatus.active
        ? true
        : false;

    FsSpreadsheet result = FsSpreadsheet(
        year: spreadSheet.year,
        month: spreadSheet.month,
        rows: fsRows,
        isFinal: isFinal);

    return result;
  }

  FsSpreadsheetRow _mapFromRow(SheetRow sheetRow) {
    List<String> fsCells = [];
    for (RowCell cell in sheetRow.rowCells) {
      fsCells.add(cell.text);
    }

    return FsSpreadsheetRow(
        date: sheetRow.date,
        isExtraRow: sheetRow.isExtraRow,
        trainingText: sheetRow.trainingText,
        rowCells: fsCells);
  }

  //-------------
  List<ActiveTrainingGroup> generateActiveTrainingGroups() {
    List<ActiveTrainingGroup> result = [];

    ActiveTrainingGroup activeTrainingGroup = ActiveTrainingGroup(
        startDate: AppData.instance.getActiveDates().first, groupNames: []);

    for (DateTime date in AppData.instance.getActiveDates()) {
      List<String> names = getGroupNames(date);
      if (listEquals(names, activeTrainingGroup.groupNames)) {
        activeTrainingGroup.endDate = date;
      } else {
        activeTrainingGroup =
            ActiveTrainingGroup(startDate: date, groupNames: names);
        activeTrainingGroup.endDate = date;
        result.add(activeTrainingGroup);
      }
    }

    return result;
  }

  ///-------------
  /// returns a list of group names for the given date
  List<String> getGroupNames(DateTime date) {
    List<String> result = [];
    for (TrainingGroup trainingGroup in AppData.instance.trainingGroups) {
      if (trainingGroup.getStartDate().isBefore(date) &&
          trainingGroup.getEndDate().isAfter(date) &&
          !_isExcludedForPeriod(trainingGroup, date)) {
        result.add(trainingGroup.name);
      }
    }
    List<String> sortGroup = ['pr', 'r1', 'r2', 'r3', 'zomer', 'zamo', 'sg'];
    result.sort((a, b) {
      int indexA = sortGroup.indexOf(a.toLowerCase());
      int indexB = sortGroup.indexOf(b.toLowerCase());
      if (indexA == -1) indexA = sortGroup.length;
      if (indexB == -1) indexB = sortGroup.length;
      return indexA.compareTo(indexB);
    });

    return result;
  }

  //--------------------------------
  int getGroupIndex(String groupName, DateTime dateTime) {
    List<String> groupNames =
        SpreadsheetGenerator.instance.getGroupNames(dateTime);
    for (int i = 0; i < groupNames.length; i++) {
      if (groupNames[i].toLowerCase() == groupName.toLowerCase()) {
        return i;
      }
    }
    return -1;
  }

  ///--------------------
  List<String> getTrainingDays({required String locale}) {
    List<String> result = [];
    for (TrainingGroup trainingGroup in AppData.instance.trainingGroups) {
      for (var weekday in trainingGroup.trainingDays) {
        String weekDayStr = AppHelper.instance
            .weekDayStringFromWeekday(weekday: weekday, locale: c.localNL);
        if (!result.contains(weekDayStr)) {
          result.add(weekDayStr);
        }
      }
    }

    return result;
  }

  //---- private --

  ///----------------
  bool _isExcludedForPeriod(TrainingGroup trainingGroup, DateTime date) {
    if (trainingGroup.getSummerPeriod().isEmpty()) {
      return false;
    }

    if (date.isAfter(trainingGroup.getSummerPeriod().fromDate) &&
        date.isBefore(trainingGroup.getSummerPeriod().toDate)) {
      return true;
    }

    return false;
  }

  ///--------------------------------
  /// build rows and first fill the spreadsheet with available trainer data
  List<SheetRow> _generateSheetRows() {
    List<TrainerAvailable> availableList =
        SpreadsheetGenerator.instance.generateAvailableTrainersCounts();

    List<SheetRow> result = [];
    int rowIdx = 0;
    for (TrainerAvailable avail in availableList) {
      SheetRow sheetRow =
          SheetRow(date: avail.date, rowIndex: rowIdx, isExtraRow: false);

      for (String groupName in getGroupNames(avail.date)) {
        int groupIndex = getGroupIndex(groupName, avail.date);
        if (groupIndex >= 0) {
          RowCell rowCell = RowCell(rowIndex: rowIdx, colIndex: groupIndex);
          rowCell.availableCounts = avail.counts[groupIndex];
          sheetRow.rowCells.add(rowCell);
        }
      }

      result.add(sheetRow);

      rowIdx++;
    }

    return result;
  }

  //--- here we fill which trainers are (not) available.
  TrainerAvailable _genAvailableCountsForDate(DateTime date) {
    List<String> groupNames = getGroupNames(date);
    TrainerAvailable available =
        TrainerAvailable(date: date, groupCount: groupNames.length);
    available.counts = [];

    for (String groepName in groupNames) {
      TrainerAvailableCounts availableCounts =
          TrainerAvailableCounts(date: date);

      List<Trainer> trainers = _getTrainersForGroup(groepName);
      for (Trainer trainer in trainers) {
        TrainerSchema trainerSchema = getSchemaFromAllTrainerData(trainer);

        int groupPref = trainer.getPrefValue(paramName: groepName);
        int dayPref = trainer.getDayPrefValue(weekday: date.weekday);

        if (trainerSchema.isEmpty()) {
          _genCountsEmptySchema(groupPref, dayPref, availableCounts, trainer);
        } else {
          _genCountsForEnteredSchema(
              trainerSchema, date.day, availableCounts, trainer, groupPref);
        }
      }

      available.counts.add(availableCounts);
    }

    return available;
  }

  void _genCountsEmptySchema(int groupPref, int dayPref,
      TrainerAvailableCounts availableCounts, Trainer trainer) {
    if (groupPref == 2 || dayPref == 2) {
      availableCounts.ifNeededBnye.add(trainer);
    } else if (groupPref == 1 && dayPref == 1) {
      availableCounts.availableBnye.add(trainer);
    } else {
      availableCounts.notAvailableBnye.add(trainer);
    }
  }

  void _genCountsForEnteredSchema(TrainerSchema trainerSchema, int day,
      TrainerAvailableCounts availableCounts, Trainer trainer, int groupPref) {
    AvailableData? availableData = trainerSchema.trainerAvailableList
        .firstWhereOrNull((e) => e.day == day);

    if (availableData != null) {
      if (availableData.value == 0) {
        availableCounts.notAvailable.add(trainer);
      } else if (availableData.value == 1) {
        if (groupPref == 2) {
          availableCounts.ifNeeded.add(trainer);
        } else {
          availableCounts.available.add(trainer);
        }
      } else if (availableData.value == 2) {
        availableCounts.ifNeeded.add(trainer);
      }
    }
  }

  ///---------------
  void _findSuitableTrainer(
      {required int rowNr, required String groupName, required DateTime date}) {
    int groupIndex = getGroupIndex(groupName, date);

    if (_spreadSheet.rows[rowNr].rowCells.length > groupIndex &&
        groupIndex >= 0) {
      LogHelper().doLog('******** dag ${date.day}  $groupName ********');

      TrainerAvailableCounts cnts =
          _spreadSheet.rows[rowNr].rowCells[groupIndex].availableCounts;

      List<TrainerPlanningRank> possibleTrainerRanks =
          _getPossibleTrainers(cnts, date, groupName);

      LogHelper().logTrainerRanks(
          ranks: possibleTrainerRanks,
          groupName: groupName,
          date: date,
          voor: true);

      _applyRanks(possibleTrainerRanks,
          rowNr: rowNr, groepName: groupName, groepIndex: groupIndex);

      LogHelper().logTrainerRanks(
          ranks: possibleTrainerRanks,
          groupName: groupName,
          date: date,
          voor: false);

      bool setTrainer = true; //assume
      if (_isThursdayAndPR(rowNr, groupName) ||
          (_isSaturday(rowNr) && !_isSaturdayAndZamo(rowNr, groupName))) {
        setTrainer = false;
      }

      if (setTrainer) {
        Trainer trainer = _getTrainerFromPossibleList(possibleTrainerRanks,
            rowNr: rowNr, groepNr: groupIndex);
        _spreadSheet.rows[rowNr].rowCells[groupIndex].setTrainer(trainer);
        LogHelper().doLog(
            '**Selected  ${trainer.firstName()} ${date.day}  $groupName');
      }
    }
  }

//-----------------------
  List<TrainerPlanningRank> _getPossibleTrainers(
      TrainerAvailableCounts cnts, DateTime date, String groupName) {
    List<TrainerPlanningRank> result = [];

    List<Trainer> trainerList = [];
    trainerList.addAll(cnts.available);
    trainerList.addAll(cnts.availableBnye);
    for (Trainer trainer in trainerList) {
      int rank = _getStartRank(trainer: trainer);
      result.add(TrainerPlanningRank(trainer: trainer, rank: rank));
      LogHelper().logStartRank(
          TrainerPlanningRank(trainer: trainer, rank: rank),
          'available',
          date,
          groupName);
    }

    trainerList = [];
    trainerList.addAll(cnts.ifNeeded);
    trainerList.addAll(cnts.ifNeededBnye);

    for (Trainer trainer in trainerList) {
      int rank =
          _getStartRank(trainer: trainer) + AppConstants().applyOnlyIfNeeded;
      result.add(TrainerPlanningRank(trainer: trainer, rank: rank));
      LogHelper().logStartRank(
          TrainerPlanningRank(trainer: trainer, rank: rank),
          'ifNeeded',
          date,
          groupName);
    }

    return result;
  }

  int _getStartRank({required Trainer trainer}) {
    PlanRankStartValue? startVal = AppData.instance.planRankValues.startValues
        .firstWhereOrNull((e) => e.trainerPk == trainer.pk);

    if (startVal != null) {
      return startVal.value;
    } else {
      PlanRankStartValue? startVal = AppData.instance.planRankValues.startValues
          .firstWhereOrNull((e) => e.trainerPk == '*');
      if (startVal != null) {
        return startVal.value;
      } else {
        return 100; //we should never come here
      }
    }
  }

  ///-------------------------
  ///
  Trainer _getTrainerFromPossibleList(
      List<TrainerPlanningRank> possibleTrainers,
      {required int rowNr,
      required int groepNr}) {
    if (possibleTrainers.length == 1) {
      return possibleTrainers.last.trainer;
    } else if (possibleTrainers.length > 1) {
      possibleTrainers.sort((a, b) => b.rank.compareTo(a.rank));
      int rank = possibleTrainers.first.rank;
      List<TrainerPlanningRank> sortedTrainers =
          possibleTrainers.where((e) => e.rank == rank).toList();
      if (sortedTrainers.length == 1) {
        return sortedTrainers.first.trainer;
      } else {
        int randomNumber = Random().nextInt(sortedTrainers.length);
        return sortedTrainers[randomNumber].trainer;
      }
    } else {
      return Trainer.empty();
    }
  }

  // Whether this trainer is already scheduled on the current day.
  bool _alreadyScheduledThisDay(Trainer trainer, SheetRow sheetRow) {
    for (RowCell rowCell in sheetRow.rowCells) {
      if (rowCell.getTrainer() == trainer) {
        return true;
      }
    }
    return false;
  }

  // here we make the rank higher or lower in order to make choice
  void _applyRanks(List<TrainerPlanningRank> trainerPlanRankList,
      {required int rowNr,
      required String groepName,
      required int groepIndex}) {
    if (!_isThursdayAndPR(rowNr, groepName)) {
      _applyDaysAvailable(trainerPlanRankList,
          rowNr: rowNr, groupIndex: groepIndex);
      _applyAlreadyScheduled(trainerPlanRankList,
          rowNr: rowNr, groupName: groepName);
      _applyAlreadyScheduledThisDay(trainerPlanRankList,
          rowNr: rowNr, groupName: groepName);
      _applyMaxTrainingCount(trainerPlanRankList,
          rowNr: rowNr, groupName: groepName);
    }
  }

  ///-- The less days a trainer is available in future the more its score goes up
  void _applyDaysAvailable(List<TrainerPlanningRank> trainerPlanRankList,
      {required int rowNr, required int groupIndex}) {
    SheetRow sheetRow = _spreadSheet.rows[rowNr];
    _buildFutureAvailablesIfNeeded(
        year: sheetRow.date.year, month: sheetRow.date.month);

    for (TrainerPlanningRank trainerRank in trainerPlanRankList) {
      Trainer trainer = trainerRank.trainer;

      SheetRow sheetRow = _spreadSheet.rows[rowNr];
      int maxAvailable = AppData.instance.futureAvailables.maxValues
              .firstWhereOrNull((e) => e.day == sheetRow.date.day)
              ?.value ??
          0;
      int daysAvailable = AppData.instance.futureAvailables.trainerValues
              .firstWhereOrNull((e) => e.trainer == trainer)
              ?.futureValues
              .firstWhereOrNull((e) => e.day == sheetRow.date.day)
              ?.value ??
          0;

      int applyValue = _calcDaysAvailableApplyValue(
          daysAvailable: daysAvailable, maxAvailable: maxAvailable);

      _adjustPlanRank(trainerRank, applyValue, '_applyDaysAvailable');
    }
  }

  ///-- Gets the available counts for a group, or creates empty counts when the cell is missing.
  TrainerAvailableCounts _getTrainerAvailbleCounts(
      int rowIndex, int groupIndex) {
    if (_spreadSheet.rows[rowIndex].rowCells.length > groupIndex) {
      return _spreadSheet.rows[rowIndex].rowCells[groupIndex].availableCounts;
    } else {
      DateTime date = _spreadSheet.rows[rowIndex].date;
      return TrainerAvailableCounts(date: date);
    }
  }

  ///-- Returns the future availability value used to adjust the trainer rank.
  int _calcDaysAvailableApplyValue(
      {required int daysAvailable, required int maxAvailable}) {
    if (maxAvailable > 0) {
      var score = (maxAvailable - daysAvailable) / maxAvailable;
      var intScore = (10 * score).toInt();
      return intScore;
    } else {
      return 0;
    }
  }

  ///-- if trainer is already scheduled before, its score goes down
  void _applyAlreadyScheduled(List<TrainerPlanningRank> trainerPlanRankList,
      {required int rowNr, required String groupName}) {
    for (TrainerPlanningRank tw in trainerPlanRankList) {
      Trainer trainer = tw.trainer;
      int value = _getRankForAlreadyScheduledDays(trainer,
          rowNr: rowNr, groupName: groupName);

      if (value != 0) {
        _adjustPlanRank(tw, value * 2, '_applyAlreadyScheduled');
      }
    }
  }

  // how often scheduled in the days before, this returns 0 or a negative number!
  int _getRankForAlreadyScheduledDays(Trainer trainer,
      {required int rowNr, required String groupName}) {
    int result = 0;

    int countDays = 0;
    bool isThursday =
        _spreadSheet.rows[rowNr].date.weekday == DateTime.thursday;

    for (int prevRowNr = rowNr - 1; prevRowNr >= 0; prevRowNr--) {
      for (RowCell rowCell in _spreadSheet.rows[prevRowNr].rowCells) {
        if (!_isThursdayAndPR(prevRowNr, groupName)) {
          Trainer schedTrainer = rowCell.getTrainer();
          if (schedTrainer == trainer) {
            // we do this to prevent that a trainer is scheduled 2 times in 1 week.
            if (countDays == 0 && isThursday) {
              result += AppConstants().applyAlreadyScheduledThisWeek;
            } else {
              result += AppConstants().applyAlreadyScheduled;
            }
          }
        }
      }
      countDays++;
    }

    return result;
  }

  void _buildFutureAvailablesIfNeeded({required int year, required int month}) {
    if (AppData.instance.futureAvailables.year !=
            AppData.instance.getActiveYear() ||
        AppData.instance.futureAvailables.month !=
            AppData.instance.getActiveMonth()) {
      FutureAvailables futureAvailables =
          _generateFutureAvailables(year: year, month: month);
      AppData.instance.futureAvailables = futureAvailables;
    }
  }

  ///-- Generates future availability values for all trainers.
  FutureAvailables _generateFutureAvailables(
      {required int year, required int month}) {
    FutureAvailables result = FutureAvailables(year: year, month: month);

    for (Trainer trainer in AppData.instance.getAllTrainers()) {
      FutureTrainerAvailable futureTrainerAvailable =
          FutureTrainerAvailable(trainer: trainer);
      result.trainerValues.add(futureTrainerAvailable);
      for (int rowNr = 0; rowNr < _spreadSheet.rows.length; rowNr++) {
        SheetRow sheetRow = _spreadSheet.rows[rowNr];
        int daysAvailable = _countDaysAvalaible(trainer, rowNr: rowNr);

        FutureAvailableValue futureAvailableValue =
            FutureAvailableValue(day: sheetRow.date.day, value: daysAvailable);
        futureTrainerAvailable.futureValues.add(futureAvailableValue);

        int maxAvailable = _countMaxAvailable(rowNr: rowNr);
        result.maxValues.add(
            FutureAvailableValue(day: sheetRow.date.day, value: maxAvailable));
      }
    }

    return result;
  }

  ///-- if trainer reached max training count its score goes down to 0
  void _applyMaxTrainingCount(List<TrainerPlanningRank> trainerPlanRankList,
      {required int rowNr, required String groupName}) {
    for (TrainerPlanningRank tw in trainerPlanRankList) {
      Trainer trainer = tw.trainer;

      int count =
          _countAlreadyScheduledDays(rowNr, trainer, groupName: groupName);

      if (count >= trainer.getMaxTrainingCountValue()) {
        _adjustPlanRank(tw, -tw.rank, '_applyMaxTrainingCount');
        tw.rank = 0; // this trainer is not available anymore
      }
    }
  }

  ///-- if trainer already scheduled this day for other groep its score goes to 0
  void _applyAlreadyScheduledThisDay(
      List<TrainerPlanningRank> trainerPlanRankList,
      {required int rowNr,
      required String groupName}) {
    for (TrainerPlanningRank tw in trainerPlanRankList) {
      Trainer trainer = tw.trainer;

      SheetRow row = _spreadSheet.rows[rowNr];
      if (_alreadyScheduledThisDay(trainer, row)) {
        _adjustPlanRank(tw, -tw.rank, '_applyAlreadyScheduledThisDay');
        tw.rank = 0; // this trainer is not available anymore
      }
    }
  }

  void _adjustPlanRank(
      TrainerPlanningRank trainerRank, int adjustValue, String reason) {
    LogHelper().logAdjustPlanRank(trainerRank, adjustValue, reason);
    trainerRank.rank = trainerRank.rank + adjustValue;
  }

  ///-- how many times this trainer is already scheduled in the days before
  int _countAlreadyScheduledDays(int rowNr, Trainer trainer,
      {required String groupName}) {
    int count = 0;
    for (int prevRowNr = rowNr - 1; prevRowNr >= 0; prevRowNr--) {
      for (RowCell rowCell in _spreadSheet.rows[prevRowNr].rowCells) {
        if (!_isThursdayAndPR(prevRowNr, groupName)) {
          Trainer schedTrainer = rowCell.getTrainer();
          if (schedTrainer == trainer) {
            count++;
          }
        }
      }
    }
    return count;
  }

  bool _isSaturday(int rowNr) {
    SheetRow sheetRow = _spreadSheet.rows[rowNr];
    return sheetRow.date.weekday == DateTime.saturday;
  }

  bool _isThursdayAndPR(int rowNr, String groupName) {
    SheetRow sheetRow = _spreadSheet.rows[rowNr];
    return sheetRow.date.weekday == DateTime.thursday &&
        groupName.toLowerCase() == 'pr';
  }

  bool _isSaturdayAndZamo(int rowNr, String groupName) {
    SheetRow sheetRow = _spreadSheet.rows[rowNr];
    return sheetRow.date.weekday == DateTime.saturday &&
        groupName == Groep.zamo.name;
  }

  // Hoe vaak is deze trainer nog beschikbaar vanaf gegeven row.
  // Hoe vaker beschikbaar hoe groter result, want dan is de kans groter dat hij/zij later alnog wordt ingepland.
  // Beschikbaar = 3, Indien nodig = 1, Niet beschikbaar = 0
  int _countDaysAvalaible(Trainer trainer, {required int rowNr}) {
    int result = 0;

    for (int rowIndex = rowNr;
        rowIndex < _spreadSheet.rows.length;
        rowIndex++) {
      SheetRow sheetRow = _spreadSheet.rows[rowIndex];
      for (int cellIndex = 0;
          cellIndex < sheetRow.rowCells.length;
          cellIndex++) {
        TrainerAvailableCounts cnts =
            _getTrainerAvailbleCounts(rowIndex, cellIndex);
        if (cnts.available.contains(trainer) ||
            cnts.availableBnye.contains(trainer)) {
          result += 3;
        } else if (cnts.ifNeeded.contains(trainer) ||
            cnts.ifNeededBnye.contains(trainer)) {
          result += 1;
        }
      }
    }

    return result;
  }

  // Maximum number of available slots from the given row.
  int _countMaxAvailable({required int rowNr}) {
    int result = 0;

    for (int i = rowNr; i < _spreadSheet.rows.length; i++) {
      SheetRow sheetRow = _spreadSheet.rows[i];
      for (int g = 0; g < sheetRow.rowCells.length; g++) {
        result += 3;
      }
    }

    return result;
  }

  // how often scheduled in the days before, this returns 0 or a negative number!
  // int _getApplyValueForAlreadyScheduledDays(Trainer trainer,
  //     {required int rowNr, required String groupName}) {
  //   int thisDay = _spreadSheet.rows[rowNr].date.day;
  //   FutureAvailables futureAvailables = AppData.instance.futureAvailables;
  //   FutureTrainerAvailable futureTrainerAvailable = futureAvailables
  //       .trainerValues
  //       .firstWhere((e) => e.trainer.pk == trainer.pk,
  //           orElse: () => FutureTrainerAvailable(trainer: trainer));
  //   FutureAvailableValue futureAvailableValue =
  //       futureTrainerAvailable.futureValues.firstWhere((e) => e.day == thisDay,
  //           orElse: () => FutureAvailableValue(day: thisDay, value: 0));

  //   return futureAvailableValue.value;
  // }

  ///-----------------------------
  void _postProcessSpreadsheet() {
    _postProcessZamo();
    _postProcessThursdayPR();
    _postProcessExcludedDays();
  }

  ///-----------------------------
  void _postProcessZamo() {
    for (SheetRow sheetRow in _spreadSheet.rows) {
      int zamoIndex = getGroupIndex(Groep.zamo.name, sheetRow.date);
      if (sheetRow.date.weekday == DateTime.saturday && zamoIndex >= 0) {
        TrainingGroup? zamoGroup =
            AppHelper.instance.getTrainingGroupByName(Groep.zamo.name);

        sheetRow.trainingText =
            zamoGroup != null ? zamoGroup.defaultTrainingText : '';

        String zamoTrainer = sheetRow.rowCells[zamoIndex].text;
        for (int i = 0; i < getGroupNames(sheetRow.date).length; i++) {
          if (sheetRow.rowCells.length > i) {
            sheetRow.rowCells[i].text = '';
          }
        }
        sheetRow.rowCells[zamoIndex].text = zamoTrainer;
      } else {
        if (sheetRow.rowCells.length > zamoIndex && zamoIndex > 0) {
          sheetRow.rowCells[zamoIndex].setTrainer(Trainer.empty());
        }
      }
    }
  }

  ///----------------------------
  void _postProcessExcludedDays() {
    for (SheetRow sheetRow in _spreadSheet.rows) {
      if (AppHelper.instance.isDateExcluded(sheetRow.date)) {
        SpecialDay? excludeDay = AppData.instance.specialDays.excludeDays
            .firstWhereOrNull((e) =>
                e.dateTime.day == sheetRow.date.day &&
                e.dateTime.month == sheetRow.date.month);
        if (excludeDay != null) {
          sheetRow.trainingText = excludeDay.description;
        }
      }
    }
  }

  ///-----------------------------
  void _postProcessThursdayPR() {
    for (SheetRow sheetRow in _spreadSheet.rows) {
      if (sheetRow.date.weekday == DateTime.thursday &&
          !AppHelper.instance.isDateExcluded(sheetRow.date)) {
        int prIndex = getGroupIndex('pr', sheetRow.date);
        if (prIndex >= 0) {
          sheetRow.rowCells[prIndex].text = '(met R1)';
        }
      }
    }
  }
}
