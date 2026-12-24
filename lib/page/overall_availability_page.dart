import 'package:rooster/data/app_data.dart';
import 'package:rooster/event/app_events.dart';
import 'package:rooster/model/app_models.dart';
import 'package:rooster/util/app_helper.dart';
import 'package:rooster/util/app_mixin.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rooster/util/spreadsheet_generator.dart';
import 'package:rooster/widget/spreadsheet_top_buttons.dart';

class OverallAvailabilityPage extends StatefulWidget {
  const OverallAvailabilityPage({super.key});

  @override
  State<OverallAvailabilityPage> createState() =>
      _OverallAvailabilityPageState();
}

class _OverallAvailabilityPageState extends State<OverallAvailabilityPage>
    with AppMixin {
  Widget _grid = Container();

  _OverallAvailabilityPageState() {
    AppEvents.onSpreadsheetReadyEvent(_onReady);
  }

  @override
  void initState() {
    super.initState();
  }

  void _onReady(SpreadsheetReadyEvent event) {
    if (mounted) {
      setState(() {
        _grid = _buildGrid();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: _grid,
    );
  }

  Widget _buildGrid() {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Scrollbar(
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal, child: _buildChild()),
      ),
    );
  }

  ///------------------------------------------------
  Widget _buildChild() {
    List<Widget> rows = [];
    rows.add(const SpreadsheetTopButtons(index: 2));
    rows.add(_buildDataTable());
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }

//--------------------------
  DataTable _buildDataTable() {
    double colSpace = AppHelper.instance.isWindows() ? 30 : 15;
    return DataTable(
      headingRowHeight: 30,
      horizontalMargin: 10,
      headingRowColor: WidgetStateColor.resolveWith((states) => c.lightblue),
      columnSpacing: colSpace,
      dataRowMinHeight: 15,
      dataRowMaxHeight: 30,
      columns: _buildHeader(),
      rows: _buildDataRows(),
    );
  }

  //-------------------------
  List<DataColumn> _buildHeader() {
    List<DataColumn> result = [];

    var headerLabels = ['dag'];

    DateTime dateTime = AppData.instance.activeTrainingGroups[0].startDate;

    for (String groupName
        in SpreadsheetGenerator.instance.getGroupNames(dateTime)) {
      headerLabels.add(groupName);
    }

    for (String label in headerLabels) {
      result.add(DataColumn(
          label: Text(label,
              style: const TextStyle(fontStyle: FontStyle.italic))));
    }
    return result;
  }

  //----------------------------------

  List<DataRow> _buildDataRows() {
    List<DataRow> result = [];

    for (int rowIndex = 0;
        rowIndex < AppData.instance.getSpreadsheet().rows.length;
        rowIndex++) {
      DateTime dateTime = AppData.instance.getSpreadsheet().rows[rowIndex].date;
      if (dateTime.weekday != DateTime.sunday) {
        result.add(DataRow(cells: _buildDataCells(rowIndex, dateTime)));
      }
    }
    return result;
  }

  //----------------------------------
  List<DataCell> _buildDataCells(int rowIndex, DateTime dateTime) {
    List<DataCell> result = [];

    result.add(_buildDayDataCell(rowIndex));

    for (String groupName
        in AppData.instance.activeTrainingGroups[0].groupNames) {
      result.add(_buildGroupDataCell(rowIndex, groupName, dateTime));
    }

    return result;
  }

  //----------------------------------
  DataCell _buildDayDataCell(int rowIndex) {
    DateTime dateTime = AppData.instance.getSpreadsheet().rows[rowIndex].date;
    String text = AppHelper.instance.getSimpleDayString(dateTime);
    return DataCell(Text(text));
  }

  //----------------------------------
  DataCell _buildGroupDataCell(
      int rowIndex, String groupName, DateTime dateTime) {
    TrainerAvailableCounts cnts =
        AppHelper.instance.getAvailableCounts(rowIndex, groupName, dateTime);

    String text = _getSummaryFormattedCounts(cnts,
        rowIndex: rowIndex, groupName: groupName);

    Color color = _buildAvailFieldColor(cnts);

    return DataCell(InkWell(
      child: Container(
        decoration: BoxDecoration(
            border: Border.all(width: 0.1, color: Colors.grey), color: color),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 2),
          child: Text(text),
        ),
      ),
      onTap: () {
        _dialogBuilder(context, rowIndex, groupName);
      },
    ));
  }

  String _getSummaryFormattedCounts(TrainerAvailableCounts cnts,
      {required rowIndex, required String groupName}) {
    String result = '${(cnts.available + cnts.availableBnye).length}, '
        '${(cnts.ifNeeded + cnts.ifNeededBnye).length}, ${cnts.notAvailable.length}';
    return result;
  }

  Color _buildAvailFieldColor(TrainerAvailableCounts cnts) {
    if (cnts.available.isNotEmpty) {
      return c.orange;
    } else if (cnts.available.isEmpty && cnts.ifNeeded.isEmpty) {
      return c.lightOrange;
    }
    return c.lightGeen;
  }

  Future<void> _dialogBuilder(
      BuildContext context, int rowIndex, String groupName) {
    DateTime dateTime = AppData.instance.getSpreadsheet().rows[rowIndex].date;
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: SizedBox(
            height: AppData.instance.screenHeight * 0.8,
            width: 500,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  height: 20,
                ),
                Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: _buildAvailDetail(rowIndex, groupName, dateTime),
                ),
                ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: const Text("Sluit"))
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvailDetail(int rowIndex, String groupName, DateTime date) {
    TrainerAvailableCounts cnts =
        AppHelper.instance.getAvailableCounts(rowIndex, groupName, date);

    List<Widget> colWidgets = [];

    colWidgets.add(const Text('* : Heeft schema nog niet ingevuld.'));
    colWidgets.add(wh.verSpace(15));
    colWidgets.add(const Text(
      'Aanwezig',
      style: TextStyle(color: Colors.green),
    ));
    colWidgets.add(_horLine());

    for (Trainer trainer in cnts.available) {
      Widget w = Text(trainer.firstName());
      colWidgets.add(w);
    }
    for (Trainer trainer in cnts.availableBnye) {
      Widget w = Text('${trainer.firstName()} *');
      colWidgets.add(w);
    }
    colWidgets.add(wh.verSpace(15));

    colWidgets.add(const Text(
      'Alleen als nodig',
      style: TextStyle(color: Colors.orange),
    ));
    colWidgets.add(_horLine());

    for (Trainer trainer in cnts.ifNeeded) {
      Widget w = Text(trainer.firstName());
      colWidgets.add(w);
    }
    for (Trainer trainer in cnts.ifNeededBnye) {
      Widget w = Text('${trainer.firstName()} *');
      colWidgets.add(w);
    }
    colWidgets.add(wh.verSpace(15));

    colWidgets.add(const Text('Niet aanwezig',
        style: TextStyle(
          color: Colors.red,
        )));
    colWidgets.add(_horLine());

    for (Trainer trainer in cnts.notAvailable) {
      Widget w = Text(trainer.firstName());
      colWidgets.add(w);
    }
    for (Trainer trainer in cnts.notAvailableBnye) {
      Widget w = Text('${trainer.firstName()} *');
      colWidgets.add(w);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: colWidgets,
    );
  }

  Divider _horLine() {
    return const Divider(
      color: Colors.grey,
    );
  }
}
