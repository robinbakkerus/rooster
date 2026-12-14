import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/event/app_events.dart';
import 'package:rooster/model/app_models.dart';
import 'package:rooster/util/app_constants.dart';
import 'package:rooster/util/app_helper.dart';
import 'package:rooster/util/app_mixin.dart';
import 'package:rooster/util/spreadsheet_generator.dart';

class SpreadsheetTrainerColumn extends StatefulWidget {
  final SheetRow sheetRow;
  final String groupName;
  final bool isEditable;
  const SpreadsheetTrainerColumn(
      {required super.key,
      required this.sheetRow,
      required this.groupName,
      required this.isEditable});

  @override
  State<SpreadsheetTrainerColumn> createState() =>
      _SpreadsheetTrainerColumnState();
}

//--------------------------------
class _SpreadsheetTrainerColumnState extends State<SpreadsheetTrainerColumn>
    with AppMixin {
  final _textTextCtrl = TextEditingController();
  int _groupIndex = 0;

  /// Initializes the selected group index and trainer text controller.
  @override
  void initState() {
    List<String> groupNames =
        SpreadsheetGenerator.instance.getGroupNames(widget.sheetRow.date);
    _groupIndex = groupNames.indexOf(widget.groupName);
    if (widget.sheetRow.rowCells.length > _groupIndex) {
      _textTextCtrl.text = widget.sheetRow.rowCells[_groupIndex].text;
    }

    super.initState();
  }

  /// Disposes the text editing controller.
  @override
  void dispose() {
    _textTextCtrl.dispose();
    super.dispose();
  }

  /// Builds the trainer field and opens the trainer dialog when editable.
  @override
  Widget build(BuildContext context) {
    if (widget.sheetRow.rowCells.length > _groupIndex) {
      String text = widget.sheetRow.rowCells[_groupIndex].text;
      if (text.isEmpty) {
        text = '           ';
      }

      return InkWell(
          onTap: _isEditable() ? () => _dialogBuilder(context) : null,
          child: Container(
              decoration: _isEditable()
                  ? BoxDecoration(
                      border: Border.all(width: 0.2, color: Colors.grey))
                  : null,
              child: _buildInkWellChild(_isEditable(), text)));
    } else {
      return Container();
    }
  }

  //--------------------------------
  Widget _buildInkWellChild(bool isEditable, String text) {
    if (isEditable || text.trim().isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(7, 2, 7, 2),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
        ),
      );
    } else {
      return wh.buildDummyDataCell();
    }
  }

  /// Checks whether the current trainer is a supervisor.
  bool _isSupervisor() => AppData.instance.getTrainer().isSupervisor();

  /// Opens the appropriate trainer selection dialog.
  Future<void> _dialogBuilder(BuildContext context) {
    if (_isSameTrainer() || _isSupervisor()) {
      return _buildDialogForSupervisorOrOtherTrainer(context);
    } else {
      return _buildDialogForSameTrainer(context);
    }
  }

  /// Builds the trainer selection dialog for supervisors or other trainers.
  Future<void> _buildDialogForSupervisorOrOtherTrainer(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: SizedBox(
            height: AppData.instance.screenHeight * 0.8,
            width: 500,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                wh.verSpace(15),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                  child: _buildDropdown(),
                ),
                wh.verSpace(15),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 8, 8),
                  child: Text(
                      'Selecteer trainer van hierboven, of geef andere tekst'),
                ),
                wh.verSpace(15),
                _buildOtherTrainerField(),
                wh.verSpace(10),
                _buildCloseAndCancelButtons(context),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds the takeover confirmation dialog for the current trainer.
  Future<void> _buildDialogForSameTrainer(BuildContext context) {
    String name = AppData.instance.getTrainer().firstName();
    String question =
        'Hallo $name wil jij training overnemen van ${_trainerName()}?';
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: SizedBox(
            height: AppData.instance.screenHeight * 0.2,
            width: 500,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 8, 8),
                  child: Text(question),
                ),
                wh.verSpace(10),
                _buildYesNoButtons(context),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds a trainer dropdown sorted by availability.
  Widget _buildDropdown() {
    final valueNotifier = ValueNotifier<Widget?>(null);

    List<DropdownItem<Widget>> items = [];
    final trainers = List<Trainer>.from(AppData.instance.getAllTrainers());
    trainers.sort((a, b) {
      int sortOnAvailableStatus(Trainer trainer) {
        int available = _isTrainerAlreadyScheduledThisDay(trainer: trainer)
            ? 0
            : trainer.getAvailableAt(
                date: widget.sheetRow.date, groupName: widget.groupName);

        return available == 1
            ? 0
            : available == 2
                ? 1
                : 2; // Sort: available (1) first, then maybe (2), then not available (0)
      }

      return sortOnAvailableStatus(a).compareTo(sortOnAvailableStatus(b));
    });
    for (var trainer in trainers) {
      _buildTrainerItems(trainer, items);
    }

    return _buildDropdownButton2(valueNotifier, items);
  }

  /// Determines if a trainer is already scheduled.
  bool _isTrainerAlreadyScheduledThisDay({required Trainer trainer}) {
    for (RowCell cell in widget.sheetRow.rowCells) {
      if (cell.text.toLowerCase() == trainer.firstName().toLowerCase()) {
        return true;
      }
    }
    return false;
  }

  /// Builds the dropdown button used to select or enter a trainer.
  DropdownButton2<Widget> _buildDropdownButton2(
      ValueNotifier<Widget?> valueNotifier, List<DropdownItem<Widget>> items) {
    return DropdownButton2(
      isExpanded: true,
      isDense: true,
      hint: Text(
        'Kies trainer, of vul zelf in',
        style: TextStyle(
          fontSize: 14,
          color: Colors.grey, //Theme.of(context).hintColor,
        ),
      ),
      valueListenable: valueNotifier,
      items: items,
      onChanged: _onDropdownSelected,
      buttonStyleData: const ButtonStyleData(
        padding: EdgeInsets.symmetric(horizontal: 16),
        height: 24,
        width: 240,
      ),
    );
  }

  /// Builds a dropdown item for the given trainer.
  void _buildTrainerItems(Trainer trainer, List<DropdownItem<Widget>> items) {
    //assume
    String reason = NotAvailableReason.isAvailable.reason;
    int available = TrainerAvailableEnum.yes.code;

    bool alreadyScheduled = _isTrainerAlreadyScheduledThisDay(trainer: trainer);
    if (alreadyScheduled) {
      reason = NotAvailableReason.alreadyScheduled.reason;
      available = TrainerAvailableEnum.no.code;
    } else {
      available = trainer.getAvailableAt(
          date: widget.sheetRow.date, groupName: widget.groupName);
      reason = (available != TrainerAvailableEnum.yes.code)
          ? trainer.getNotAvailableReason(
              date: widget.sheetRow.date, groupName: widget.groupName)
          : NotAvailableReason.isAvailable.reason;
    }

    Widget trainerWidget =
        _buildListItem(available: available, trainer: trainer, reason: reason);

    items.add(
      DropdownItem(
        value: Text(trainer.firstName()),
        height: 30,
        child: trainerWidget,
      ),
    );
  }

  /// Builds a dropdown row showing the trainer name and availability.
  Widget _buildListItem(
      {required int available,
      required Trainer trainer,
      required String reason}) {
    return Row(children: [
      wh.horSpace(5),
      SizedBox(
          width: 100,
          child: Text(trainer.firstName(),
              style: TextStyle(fontSize: 16, color: Colors.black))),
      wh.horSpace(5),
      wh.buildAvailableWidget(value: available, reason: reason),
      wh.horSpace(5),
    ]);
  }

  /// Updates the trainer text when a dropdown item is selected.
  void _onDropdownSelected(Object? value) {
    setState(() {
      Text textWidget = value as Text;
      String selectedTrainerName = textWidget.data ?? '';
      if (selectedTrainerName.contains('(')) {
        selectedTrainerName = selectedTrainerName.split('(')[0].trim();
      }
      _textTextCtrl.text = selectedTrainerName;
    });
  }

  /// Determines whether the trainer field can be edited for this row and group.
  bool _isEditable() {
    if (_isSaturday() && !_isZamo()) {
      return false;
    } else if (!_isSaturday() && _isZamo()) {
      return false;
    } else if (_isThursday() && _isStartersGroup()) {
      return false;
    } else {
      return widget.isEditable;
    }
  }

  /// Checks whether the sheet row is for a Saturday.
  bool _isSaturday() {
    return widget.sheetRow.date.weekday == DateTime.saturday;
  }

  /// Checks whether the sheet row is for a Thursday.
  bool _isThursday() {
    return widget.sheetRow.date.weekday == DateTime.thursday;
  }

  /// Checks whether the field belongs to the Zamo group.
  bool _isZamo() {
    return widget.groupName.toLowerCase() == Groep.zamo.name.toLowerCase();
  }

  /// Checks whether the field belongs to the starters group.
  bool _isStartersGroup() {
    return widget.groupName.toLowerCase() == Groep.sg.name.toLowerCase();
  }

  /// Gets the trainer name stored in the current group cell.
  String _trainerName() {
    return widget.sheetRow.rowCells[_groupIndex].text;
  }

  /// Checks whether the stored trainer is the currently logged-in trainer.
  bool _isSameTrainer() {
    String name = _trainerName();
    Trainer trainer = AppHelper.instance.findTrainerByFirstName(name);
    if (!trainer.isEmpty()) {
      return trainer.pk == AppData.instance.getTrainer().pk;
    } else {
      return false;
    }
  }

  /// Builds the text field for entering or changing a trainer name.
  Widget _buildOtherTrainerField() {
    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: TextField(
        controller: _textTextCtrl,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'Trainer (of iemand anders)',
          isDense: true, // Added this
        ),
      ),
    );
  }

  /// Builds the save and cancel buttons for trainer selection dialogs.
  Widget _buildCloseAndCancelButtons(BuildContext context) {
    return Row(
      children: [
        TextButton(
            onPressed: () {
              AppEvents.fireSpreadsheetTrainerUpdated(
                  widget.sheetRow.rowIndex, _groupIndex, _textTextCtrl.text);

              Navigator.of(context, rootNavigator: true)
                  .pop(); // dismisses only the dialog and returns nothing
            },
            child: const Text("Save", style: TextStyle(color: Colors.green))),
        wh.horSpace(10),
        TextButton(
            onPressed: () {
              Navigator.of(context, rootNavigator: true)
                  .pop(); // dismisses only the dialog and returns nothing
            },
            child: const Text("Cancel", style: TextStyle(color: Colors.red))),
      ],
    );
  }

  /// Builds the yes and no buttons for takeover confirmation dialogs.
  Widget _buildYesNoButtons(BuildContext context) {
    return Row(
      children: [
        TextButton(
            onPressed: () {
              AppEvents.fireSpreadsheetTrainerUpdated(widget.sheetRow.rowIndex,
                  _groupIndex, AppData.instance.getTrainer().firstName());

              Navigator.of(context, rootNavigator: true)
                  .pop(); // dismisses only the dialog and returns nothing
            },
            child: const Text("Ja", style: TextStyle(color: Colors.green))),
        wh.horSpace(10),
        TextButton(
            onPressed: () {
              Navigator.of(context, rootNavigator: true)
                  .pop(); // dismisses only the dialog and returns nothing
            },
            child: const Text(
              "Nee",
              style: TextStyle(color: Colors.red),
            )),
      ],
    );
  }
}
