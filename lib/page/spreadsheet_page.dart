import 'package:rooster/controller/app_controler.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/event/app_events.dart';
import 'package:rooster/model/app_models.dart';
import 'package:rooster/page/trainer_scheduled_count.dart';
import 'package:rooster/util/app_constants.dart';
import 'package:rooster/util/app_helper.dart';
import 'package:rooster/util/app_mixin.dart';
import 'package:rooster/util/spreadsheet_generator.dart';
import 'package:rooster/widget/animated_fab.dart';
import 'package:rooster/widget/spreadsheet_extra_day_field.dart';
import 'package:rooster/widget/spreadsheet_top_buttons.dart';
import 'package:rooster/widget/spreadsheet_trainer_field.dart';
import 'package:rooster/widget/spreadsheet_training_field.dart';
import 'package:material_ui/material_ui.dart';
// ignore: depend_on_referenced_packages
import 'package:collection/collection.dart';

class SpreadsheetPage extends StatefulWidget {
  const SpreadsheetPage({super.key});

  @override
  State<SpreadsheetPage> createState() => _SpreadsheetPageState();
}

//-------------------
class _SpreadsheetPageState extends State<SpreadsheetPage> with AppMixin {
  SpreadSheet _spreadSheet = SpreadSheet(
      year: AppData.instance.getActiveYear(),
      month: AppData.instance.getActiveMonth());

  Widget _dataGrid = Container();
  bool _fabVisible = false;

  _SpreadsheetPageState();

  @override
  void initState() {
    AppEvents.onSpreadsheetReadyEvent(_onReady);
    AppEvents.onTrainingUpdatedEvent(_onTrainingUpdated);
    AppEvents.onExtraDayUpdatedEvent(_onExtraDayUpdated);
    AppEvents.onSpreadsheetTrainerUpdatedEvent(_onSpreadTrainerUpdated);

    _spreadSheet = AppData.instance.getSpreadsheet();

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
      floatingActionButton: _buildFab(),
    );
  }

  //---------------------------------
  Widget _buildBody() {
    _dataGrid = _buildGrid(context);
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
          scrollDirection: Axis.horizontal, child: _dataGrid),
    );
  }

  //--------------------------------
  Widget? _buildFab() {
    bool isSaved = AppData.instance.getSpreadsheet().isSaved;
    if (_isDirty() || !isSaved) {
      if (!_fabVisible) {
        wh.playWhooshSound();
      }
      _fabVisible = true;
      return FloatingActionButton(
        onPressed: _saveSpreadsheetMutations,
        hoverColor: Colors.greenAccent,
        child: const AnimatedFab(),
      );
    } else {
      _fabVisible = false;
      return null;
    }
  }

  // Indicates whether the spreadsheet can currently be edited.
  bool _isEditable() {
    return (AppData.instance.getSpreadsheet().status ==
            SpreadsheetStatus.opened ||
        _isDirty() ||
        (AppData.instance.getSpreadsheet().status ==
                SpreadsheetStatus.underConstruction &&
            AppData.instance.getTrainer().isSupervisor()));
  }

  //--------------------------------
  bool _isSupervisor() {
    return AppData.instance.getTrainer().isSupervisor();
  }

  Widget _buildGrid(BuildContext context) {
    bool hasSummer = _hasSummerTraining();
    return hasSummer ? _buildSummerGrid(context) : _buildDefaultGrid(context);
  }

  // Builds the default spreadsheet grid for training groups.
  // Here we always have 1 DataTable, hence 1 blue header.
  // If the there is nor corresponding Spreadsheet RowCell we make the training field grey
  Widget _buildDefaultGrid(BuildContext context) {
    List<Widget> rows = [];
    rows.add(const SpreadsheetTopButtons(index: 0));

    List<String> useGroupNames = [];
    for (int i = 0; i < AppData.instance.activeTrainingGroups.length; i++) {
      ActiveTrainingGroup grp = AppData.instance.activeTrainingGroups[i];

      if (grp.groupNames.length > useGroupNames.length) {
        useGroupNames = [];
        useGroupNames.addAll(grp.groupNames);
      }
    }

    //  we only have 1 DataTable and the blue header contains useGroupNames
    rows.add(_buildDefaultDataTable(context, useGroupNames));
    rows.add(_buildButtons());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: rows,
    );
  }

  // Builds the spreadsheet grid for training groups in one of the rows contains "zomer"
  // In that case, we may multiple DataTable(s) and each will have a blue header
  Widget _buildSummerGrid(BuildContext context) {
    List<Widget> rows = [];
    rows.add(const SpreadsheetTopButtons(index: 0));

    for (int i = 0; i < AppData.instance.activeTrainingGroups.length; i++) {
      // we may have more DataTable(s) !
      Widget? widget = _buildSummerDataTable(context, i);
      if (widget != null) {
        rows.add(widget);
      }
    }
    rows.add(_buildButtons());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: rows,
    );
  }

  // Returns whether any active training group includes summer training.
  bool _hasSummerTraining() {
    for (int i = 0; i < AppData.instance.activeTrainingGroups.length; i++) {
      var grp = AppData.instance.activeTrainingGroups[i];
      if (grp.groupNames.contains(Groep.zomer.name)) {
        return true;
      }
    }
    return false;
  }

  // Builds the standard table across the entire spreadsheet.
  Widget _buildDefaultDataTable(
      BuildContext context, List<String> useGroupNames) {
    // Nothing to display when there are no active training groups.
    if (AppData.instance.activeTrainingGroups.isEmpty) {
      return Container();
    }

    double colSpace = AppHelper.instance.isWindows() ? 25 : 10;

    // We use the entire spreadheet!
    DateTime startDate = AppData.instance.activeTrainingGroups.first.startDate;
    DateTime? endDate = AppData.instance.activeTrainingGroups.last.endDate;

    List<DataColumn> header = _buildHeader(startDate, useGroupNames);
    return DataTable(
      headingRowHeight: 30,
      horizontalMargin: 10,
      headingRowColor: WidgetStateColor.resolveWith((states) => c.lonuBlauw),
      columnSpacing: colSpace,
      dataRowMinHeight: 15,
      dataRowMaxHeight: 30,
      columns: header,
      rows: _buildDataRows(
          headerLength: header.length, startDate: startDate, endDate: endDate!),
    );
  }

  // Builds the DataTable using the start/end date of AppData.instance.activeTrainingGroups[index]
  Widget? _buildSummerDataTable(BuildContext context, int index) {
    double colSpace = AppHelper.instance.isWindows() ? 25 : 10;
    DateTime startDate = AppData.instance.activeTrainingGroups[index].startDate;
    DateTime? endDate = AppData.instance.activeTrainingGroups[index].endDate;

    List<DataColumn> header = _buildHeader(startDate, []);
    List<DataRow> dataRows = _buildDataRows(
        headerLength: header.length, startDate: startDate, endDate: endDate!);
    if (dataRows.isNotEmpty) {
      return DataTable(
        headingRowHeight: 30,
        horizontalMargin: 10,
        headingRowColor: WidgetStateColor.resolveWith((states) => c.lonuBlauw),
        columnSpacing: colSpace,
        dataRowMinHeight: 15,
        dataRowMaxHeight: 30,
        columns: header,
        rows: dataRows,
      );
    } else {
      return null;
    }
  }

  //-------------------------
  List<DataColumn> _buildHeader(DateTime date, List<String> useGroupNames) {
    List<DataColumn> result = [];

    List<String> groupNames = SpreadsheetGenerator.instance.getGroupNames(date);
    String trainingText = groupNames.length > 2 ? 'Training' : 'Zomer training';

    result.add(const DataColumn(
        label: Text('Dag', style: TextStyle(fontStyle: FontStyle.italic))));
    result.add(DataColumn(
        label: Text(trainingText,
            style: const TextStyle(fontStyle: FontStyle.italic))));

    //if we a summer training, we remove last column 'zamo'
    if (groupNames.length == 2) {
      groupNames.removeLast();
    }

    if (useGroupNames.isEmpty) {
      useGroupNames.addAll(groupNames);
    }

    for (String groupName in useGroupNames) {
      result.add(DataColumn(
          label: Text(_formatHeader(groupName),
              style: const TextStyle(fontStyle: FontStyle.italic))));
    }

    return result;
  }

  //------------------------------
  String _formatHeader(String header) {
    if (header.length < 3) {
      return header.toUpperCase();
    } else if (header.toLowerCase() == 'zamo') {
      return 'ZaMo';
    } else if (header.toLowerCase() == 'zomer') {
      return 'Gecombineerd';
    } else {
      return header;
    }
  }

  //------------------------------
  List<DataRow> _buildDataRows(
      {required int headerLength,
      required DateTime startDate,
      required DateTime endDate}) {
    List<DataRow> dataRows = [];

    _spreadSheet.rows.sort((a, b) => a.date.compareTo(b.date));

    for (SheetRow fsRow in _spreadSheet.rows) {
      if (fsRow.date.isBefore(startDate) || fsRow.date.isAfter(endDate)) {
        continue;
      }

      WidgetStateColor col = _getRowColor(fsRow);

      List<DataCell> cells =
          _buildDataCells(row: fsRow, startDate: startDate, endDate: endDate);
      int cellLength = cells.length;

      if (cellLength == headerLength || cellLength == 0) {
        // do nothing.
      } else if (cellLength < headerLength) {
        _addDummyCells(headerLength, cellLength, cells);
      } else if (cellLength > headerLength) {
        _moveLeftZamoCell(date: fsRow.date, cells: cells);
      }

      if (cells.isNotEmpty) {
        DataRow dataRow = DataRow(cells: cells, color: col);
        dataRows.add(dataRow);
      }
    }

    return dataRows;
  }

  // Add placeholder cells for missing table columns.
  void _addDummyCells(int headerLength, int cellLength, List<DataCell> cells) {
    for (int i = 0; i < headerLength - cellLength; i++) {
      cells.add(DataCell(wh.buildDummyDataCell()));
    }
  }

  // Add placeholder cells for missing table columns.
  void _moveLeftZamoCell(
      {required DateTime date, required List<DataCell> cells}) {
    if (date.weekday == DateTime.saturday) {
      cells[2] = cells[3];
    }
    cells.removeLast();
  }

  //------------------------------
  WidgetStateColor _getRowColor(SheetRow fsRow) {
    WidgetStateColor col =
        WidgetStateColor.resolveWith((states) => Colors.white);
    if (fsRow.isExtraRow) {
      col = WidgetStateColor.resolveWith((states) => c.lonuExtraDag);
    } else if (AppHelper.instance.isDateExcluded(fsRow.date)) {
      col = WidgetStateColor.resolveWith((states) => c.lonuExtraDag);
    } else if (_isSpecialeDag(fsRow)) {
      col = WidgetStateColor.resolveWith((states) => c.lonuSpecialeDag);
    } else if (_isSpecialeSaturday(fsRow)) {
      col = WidgetStateColor.resolveWith((states) => c.lonuSpecialeZaterDag);
    } else if (fsRow.date.weekday == DateTime.saturday) {
      col = WidgetStateColor.resolveWith((states) => c.lonuZaterDag);
    } else if (fsRow.date.weekday == DateTime.tuesday) {
      col = WidgetStateColor.resolveWith((states) => c.lonuDinsDag);
    } else if (fsRow.date.weekday == DateTime.thursday) {
      col = WidgetStateColor.resolveWith((states) => c.lonuDonderDag);
    }
    return col;
  }

  //-------------------------------------------------------------
  bool _isSpecialeDag(SheetRow fsRow) {
    return fsRow.trainingText.trim().startsWith('*') &&
        fsRow.trainingText.trim().length > 2 &&
        (fsRow.date.weekday == DateTime.tuesday ||
            fsRow.date.weekday == DateTime.thursday);
  }

  bool _isSpecialeSaturday(SheetRow fsRow) {
    return fsRow.trainingText.trim().startsWith('*') &&
        fsRow.trainingText.trim().length > 2 &&
        fsRow.date.weekday == DateTime.saturday;
  }

  //------------------------------
  List<DataCell> _buildDataCells(
      {required SheetRow row,
      required DateTime startDate,
      required DateTime endDate}) {
    List<DataCell> result = [];

    if (!_showThisRow(row)) {
      return [];
    }

    result.add(_buildDayCell(row));
    result.add(_buildTrainingCell(row));

    List<String> groupNames =
        SpreadsheetGenerator.instance.getGroupNames(row.date);

    if (AppHelper.instance.isDateExcluded(row.date)) {
      for (int i = 0; i < groupNames.length; i++) {
        result.add(DataCell(wh.buildDummyDataCell()));
      }
    } else if (!row.isExtraRow) {
      for (int i = 0; i < groupNames.length; i++) {
        result.add(_buildTrainerCell(row, groupNames[i]));
      }
    } else {
      for (int i = 0; i < groupNames.length; i++) {
        result.add(DataCell(wh.buildDummyDataCell()));
      }
    }

    return result;
  }

  //------------------------------------
  bool _showThisRow(SheetRow row) {
    return row.date.weekday != DateTime.sunday || row.isExtraRow;
  }

  //----------------------------
  DataCell _buildTrainerCell(SheetRow sheetRow, String groupName) {
    return DataCell(SpreadsheetTrainerColumn(
        key: UniqueKey(),
        sheetRow: sheetRow,
        groupName: groupName,
        isEditable: _isEditable()));
  }

  //----------------------------
  DataCell _buildDayCell(SheetRow sheetRow) {
    return DataCell(SpreadsheetDayColumn(key: UniqueKey(), sheetRow: sheetRow));
  }

  //----------------------------
  DataCell _buildTrainingCell(SheetRow sheetRow) {
    double w = AppHelper.instance.isWindows() || AppHelper.instance.isTablet()
        ? 200
        : 80;
    return DataCell(Container(
        decoration:
            BoxDecoration(border: Border.all(width: 0.1, color: c.orange)),
        width: w,
        child: SpreadsheetTrainingColumn(
          key: UniqueKey(),
          sheetRow: sheetRow,
          isEditable: _isEditable(),
        )));
  }

  //----------------------------
  Widget _buildButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        wh.verSpace(10),
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            wh.horSpace(10),
            _buildReGenerateButtonIfNeeded(),
            wh.horSpace(10),
            _buildInfoButton(),
            wh.horSpace(20),
            _buildActionButton(context),
          ],
        ),
        wh.verSpace(10),
        _buildFooter(),
      ],
    );
  }

  Widget _buildReGenerateButtonIfNeeded() {
    if (AppData.instance.getSpreadsheet().status ==
            SpreadsheetStatus.underConstruction ||
        _isDirty()) {
      return OutlinedButton(
          onPressed: _reGenerateSpreadsheet,
          child: const Text('Genereer opnieuw'));
    } else {
      return Container();
    }
  }

  InkWell _buildInfoButton() {
    return InkWell(
        onTap: _onShowSpreadsheetInfo,
        child: const Icon(
          Icons.info_outline,
          size: 32,
          color: Colors.lightBlue,
        ));
  }

  Widget _buildFooter() {
    if (_spreadSheet.status == SpreadsheetStatus.underConstruction &&
        !_spreadSheet.isSaved) {
      return Row(
        children: [
          wh.horSpace(20),
          Text('Schema is nog NIET opgeslagen',
              style: const TextStyle(fontSize: 16, color: Colors.orange)),
        ],
      );
    } else if (_spreadSheet.status == SpreadsheetStatus.opened) {
      return Row(
        children: [
          wh.horSpace(40),
          Text('Schema is geopend voor wijziging(en)',
              style: const TextStyle(fontSize: 20, color: Colors.orange)),
        ],
      );
    } else if (_isDirty()) {
      return Row(
        children: [
          wh.horSpace(40),
          Text('Schema is aangepast, vergeet niet op te slaan!',
              style: const TextStyle(fontSize: 20, color: Colors.orange)),
        ],
      );
    } else {
      return Container();
    }
  }

  //----------------------------
  Widget _buildActionButton(BuildContext context) {
    if (AppData.instance.getSpreadsheet().status == SpreadsheetStatus.active) {
      return _buildActionButtonPublishedSpreadsheet();
    } else if (AppData.instance.getSpreadsheet().status ==
            SpreadsheetStatus.underConstruction &&
        _isSupervisor()) {
      return _buildActionButtonsNewSpreadsheet();
    } else {
      return Container();
    }
  }

  /// Builds the available action buttons for a spreadsheet under construction.
  Widget _buildActionButtonsNewSpreadsheet() {
    final activeDate = AppData.instance.getActiveDate();
    final lastFinalSpreadDate = AppData.instance.lastFinalSpreadDate;

    final enableButton =
        activeDate.isBefore(lastFinalSpreadDate.add(Duration(days: 45)));

    VoidCallback? onPress = enableButton ? _onConfirmFinalizeSpreadsheet : null;
    String tooltipMsg = enableButton
        ? 'Hiermee maak je het schema definitief'
        : 'Ja kan nog niet definitief maken, voordat de vorige maand definitief is!';
    return Row(
      children: [
        Tooltip(
          message: tooltipMsg,
          child: OutlinedButton(
              onPressed: onPress, child: const Text('Maak schema definitief ')),
        ),
      ],
    );
  }

  /// Builds the action button for reopening an active spreadsheet for changes.
  Widget _buildActionButtonPublishedSpreadsheet() {
    if (AppData.instance.getSpreadsheet().status == SpreadsheetStatus.active) {
      return OutlinedButton(
          onPressed: _buildOpenSchemaAlertDialog,
          child: const Text('Maak schema open voor wijziging(en)'));
    } else {
      return Container();
    }
  }

  /// Regenerates the spreadsheet and notifies listeners when it is ready.
  void _reGenerateSpreadsheet() async {
    SpreadSheet updatedSpreadSheet =
        await AppController.instance.regenerateSpreadsheet();
    AppData.instance.updateSpreadsheet(updatedSpreadSheet);
    AppEvents.fireSpreadsheetReady();
  }

  ///--------------------------------------------------------
  void _onShowSpreadsheetInfo() {
    _buildDialogSpreadsheetInfo(context);
  }

  void _onConfirmFinalizeSpreadsheet() {
    _makeSpreadFinalAfterConfirm(context, _areProgramFieldSet());
  }

  void _saveSpreadsheetMutations() async {
    await AppController.instance.updateSpreadsheet(_spreadSheet);
    AppData.instance.getSpreadsheet().status =
        AppData.instance.getOriginalpreadsheet().status;
    AppData.instance.getSpreadsheet().isSaved = true;
    wh.showSnackbar('Wijzigingen zijn doorgevoerd', color: Colors.lightGreen);
    AppEvents.fireSpreadsheetReady();
  }

  Future<SpreadSheet> _makeSpreadsheetFinal(BuildContext context) async {
    SpreadSheet finalizedSpreadsheet =
        await AppController.instance.finalizeSpreadsheet(_spreadSheet);
    AppData.instance.getSpreadsheet().status = SpreadsheetStatus.active;
    AppEvents.fireSpreadsheetReady();
    wh.showSnackbar('Training schema is nu definitief!');
    return finalizedSpreadsheet;
  }

  void _buildDialogSpreadsheetInfo(BuildContext context) {
    Widget closeButton = TextButton(
      onPressed: () {
        Navigator.of(context, rootNavigator: true)
            .pop(); // dismisses only the dialog and returns nothing
      },
      child: const Text("Close"),
    ); // set up the AlertDialog
    AlertDialog alert = AlertDialog(
      title: const Text("Trainer: aantal trainingen."),
      // content: Text(_getTrainerDeployed()),
      content: TrainerScheduledCount(spreadSheet: _spreadSheet),
      actions: [
        closeButton,
      ],
    ); // show the dialog
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }

  //----------------------------------
  void _buildOpenSchemaAlertDialog() {
    String content = '''
Dit schema is gepubliceerd!
Weet je zeker dat je wijzigingen wilt aanbrengen?
''';
    wh.showConfirmDialog(context,
        title: 'Trainingschema',
        content: content,
        yesFunction: () => _handleYes());
  }

  //-------------------------------
  void _handleYes() {
    setState(() {
      AppData.instance.getSpreadsheet().status = SpreadsheetStatus.opened;
      AppEvents.fireSpreadsheetReady();
    });
  }

  void _makeSpreadFinalAfterConfirm(
      BuildContext context, bool allProgramFieldSet) {
    String msg = allProgramFieldSet
        ? "Weet je zeker dat je het schema van ${AppData.instance.getActiveMonthAsString()} definitief wilt maken"
        : "Eerst moeten alle trainingen gevuld zijn!";
    Widget cancelButton = TextButton(
      child: const Text("Cancel"),
      onPressed: () {
        Navigator.of(context, rootNavigator: true)
            .pop(); // dismisses only the dialog and returns nothing
      },
    );
    Widget continueButton = TextButton(
      onPressed: allProgramFieldSet
          ? () {
              _makeSpreadsheetFinal(context);

              Navigator.of(context, rootNavigator: true)
                  .pop(); // dismisses only the dialog and returns nothing
            }
          : null,
      child: const Text("Continue"),
    ); // set up the AlertDialog
    AlertDialog alert = AlertDialog(
      title: const Text("Schema definitief maken"),
      content: Text(msg),
      actions: [
        continueButton,
        cancelButton,
      ],
    ); // show the dialog
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }

  bool _areProgramFieldSet() {
    List<SheetRow> emptyPrograms = _spreadSheet.rows
        .where((e) =>
            e.date.weekday != DateTime.saturday &&
            e.date.weekday != DateTime.sunday &&
            e.trainingText.isEmpty)
        .toList();
    return emptyPrograms.isEmpty;
  }

  void _onReady(SpreadsheetReadyEvent event) {
    if (mounted) {
      setState(() {
        _spreadSheet = AppData.instance.getSpreadsheet();
        _buildBody();

        if (AppData.instance.getSpreadsheet().status ==
            SpreadsheetStatus.active) {
          wh.showSnackbar('Schema is al definitief!', color: Colors.orange);
        } else if (AppData.instance.getSpreadsheet().status ==
            SpreadsheetStatus.old) {
          wh.showSnackbar('Schema is verlopen!', color: Colors.orange);
        }
      });
    }
  }

  void _onTrainingUpdated(TrainingUpdatedEvent event) {
    if (mounted) {
      _spreadSheet.rows[event.rowIndex].trainingText = event.training;
      AppData.instance.updateSpreadsheet(_spreadSheet);
      AppEvents.fireSpreadsheetReady();
    }
  }

  void _onExtraDayUpdated(ExtraDayUpdatedEvent event) {
    if (event.text == c.removeExtraSpreadsheetRow) {
      _removeExtraRow(event);
    } else {
      _extraRowExists(event) ? _updateExtraRow(event) : _addExtraRow(event);
    }
    AppData.instance.updateSpreadsheet(_spreadSheet);
    AppEvents.fireSpreadsheetReady();
  }

  void _onSpreadTrainerUpdated(SpreadsheetTrainerUpdatedEvent event) {
    if (mounted) {
      _spreadSheet.rows[event.rowIndex].rowCells[event.colIndex].text =
          event.text;
      AppData.instance.updateSpreadsheet(_spreadSheet);
      AppEvents.fireSpreadsheetReady();
    }
  }

  void _addExtraRow(ExtraDayUpdatedEvent event) {
    int index = _spreadSheet.rows.length;
    DateTime date = DateTime(AppData.instance.getActiveYear(),
        AppData.instance.getActiveMonth(), event.dag);
    SheetRow extraRow = SheetRow(rowIndex: index, date: date, isExtraRow: true);
    extraRow.trainingText = event.text;
    _spreadSheet.rows.add(extraRow);
  }

  void _updateExtraRow(ExtraDayUpdatedEvent event) {
    DateTime actDate = AppData.instance.getActiveDate();
    DateTime date = DateTime(actDate.year, actDate.month, event.dag);
    SheetRow? sheetRow = AppData.instance
        .getSpreadsheet()
        .rows
        .firstWhereOrNull((e) => e.date == date && e.isExtraRow);
    if (sheetRow != null) {
      sheetRow.trainingText = event.text;
    }
  }

  void _removeExtraRow(ExtraDayUpdatedEvent event) {
    DateTime actDate = AppData.instance.getActiveDate();
    DateTime date = DateTime(actDate.year, actDate.month, event.dag);
    SheetRow? sheetRow = _spreadSheet.rows
        .firstWhereOrNull((e) => e.date == date && e.isExtraRow);
    _spreadSheet.rows.remove(sheetRow);
  }

  bool _extraRowExists(ExtraDayUpdatedEvent event) {
    DateTime actDate = AppData.instance.getActiveDate();
    DateTime date = DateTime(actDate.year, actDate.month, event.dag);
    return AppData.instance
            .getSpreadsheet()
            .rows
            .firstWhereOrNull((e) => e.date == date && e.isExtraRow) !=
        null;
  }

  bool _isDirty() {
    bool result = AppData.instance.isSpreadsheetDirty();
    return result;
  }
}
