import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rooster/admin_pages/sync_trainer_data.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/data/populate_data.dart' as p;
import 'package:rooster/model/app_models.dart';
import 'package:rooster/repo/firestore_helper.dart';
import 'package:rooster/service/dbs.dart';
import 'package:rooster/util/app_mixin.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> with AppMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: wh.adminPageAppBar(context, 'Admin page'),
      body: Center(
        child: Column(
          children: [
            OutlinedButton(
                onPressed: _addTrainers, child: const Text('Add trainers')),
            OutlinedButton(
                onPressed: _removeAccessCodePref,
                child: const Text('Remove access code pref')),
            OutlinedButton(
                onPressed: _addTrainerSchemas,
                child: const Text('add trainer schemas')),
            OutlinedButton(
                onPressed: _saveFsSpreadsheet,
                child: const Text('Save spreadsheet')),
            OutlinedButton(
                onPressed: _deleteOldLogs,
                child: const Text('Delete old logs')),
            OutlinedButton(
                onPressed: _deleteOldErrors,
                child: const Text('Delete old errors')),
            OutlinedButton(
                onPressed: _deleteOldSchemaAndSpreadsheet,
                child: const Text('Delete old schema en spreadsheet')),
            OutlinedButton(
                onPressed: _deleteOldMails,
                child: const Text('Delete old mails')),
            OutlinedButton(
                onPressed: _addMetaData, child: const Text('Add MetaData')),
            OutlinedButton(
                onPressed: _sendEmail, child: const Text('Send email')),
            OutlinedButton(
                onPressed: _syncTrainerData,
                child: Text(_syncTrainerDataMsg())),
            // OutlinedButton(
            //     onPressed: _sendAccessCodes,
            //     child: const Text('Email accesscodes')),
            // OutlinedButton(
            //     onPressed: _signUpOrSignIn, child: const Text('SignUp')),
            // OutlinedButton(
            //     onPressed: _updateFirebase,
            //     child: const Text('Update Firebase')),
            // OutlinedButton(
            //     onPressed: _updateTrainerSchemas,
            //     child: const Text('Update Trainer schema in Firebase')),
          ],
        ),
      ),
    );
  }
  //------------------ private -------------------------

  void _addTrainers() {
    List<Trainer> trainers = _allTrainers();

    for (Trainer trainer in trainers) {
      Dbs.instance.createOrUpdateTrainer(trainer);
    }
  }

  List<Trainer> _allTrainers() {
    List<Trainer> trainers = [
      p.trainerMerijn,
      p.trainerPaula,
      p.trainerRobin,
      p.trainerFried,
      p.trainerHuib,
      p.trainerJanneke,
      p.trainerJeroen,
      p.trainerMaria,
      p.trainerOlav,
      p.trainerPauline,
      p.trainerRonald,
      p.trainerCyriel,
    ];
    return trainers;
  }

  void _removeAccessCodePref() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString('ac', '');
  }

  void _addTrainerSchemas() async {
    List<TrainerSchema> schemas = [
      p.trainerSchemasAnne,
      p.trainerSchemasCyriel,
      p.trainerSchemasFried,
      p.trainerSchemasHuib,
      p.trainerSchemasJanneke,
      p.trainerSchemasMaria,
      p.trainerSchemasMaria,
      p.trainerSchemasOlav,
      p.trainerSchemasPaula,
      p.trainerSchemasPauline,
      p.trainerSchemasRonald,
      p.trainerSchemasJeroen,
      p.trainerSchemasRobin,
    ];

    for (TrainerSchema ts in schemas) {
      Dbs.instance.createOrUpdateTrainerSchemas(ts, updateSchema: false);
    }
  }

  void _saveFsSpreadsheet() async {
    FsSpreadsheet fsSpreadsheet = p.allFsSpreadsheets[0]; //januari
    await Dbs.instance.saveFsSpreadsheet(fsSpreadsheet);
    fsSpreadsheet = p.allFsSpreadsheets[1]; //februari
    await Dbs.instance.saveFsSpreadsheet(fsSpreadsheet);
  }

  void _deleteOldLogs() async {
    CollectionReference logRef =
        FirestoreHelper.instance.collectionRef(FsCol.logs);
    bool firstOne =
        true; // dont remove all logs becauce then de whole table is gone
    try {
      await logRef.get().then((querySnapshot) {
        for (var doc in querySnapshot.docs) {
          if (!firstOne) {
            doc.reference.delete();
          }
          firstOne = false;
        }
      });
    } catch (e, stackTrace) {
      log('Error deleting old logs: $e');
      log(stackTrace.toString());
    }
  }

  void _deleteOldErrors() async {
    CollectionReference logRef =
        FirestoreHelper.instance.collectionRef(FsCol.error);
    bool firstOne =
        true; // dont remove all logs becauce then de whole table is gone
    try {
      await logRef.get().then((querySnapshot) {
        for (var doc in querySnapshot.docs) {
          if (!firstOne) {
            doc.reference.delete();
          }
          firstOne = false;
        }
      });
    } catch (e, stackTrace) {
      log('Error deleting old errors: $e');
      log(stackTrace.toString());
    }
  }

  void _deleteOldMails() async {
    int count = 0;
    CollectionReference mailRef =
        FirestoreHelper.instance.collectionRef(FsCol.mail);
    bool firstOne = true;
    try {
      final querySnapshot = await mailRef.get();
      for (final doc in querySnapshot.docs) {
        if (firstOne) {
          firstOne = false;
        } else {
          await doc.reference.delete();
          count++;
        }
      }
    } catch (e, stackTrace) {
      log('Error deleting old mails: $e');
      log(stackTrace.toString());
    }
    log('Deleted $count old mails');
  }

  void _deleteOldSchemaAndSpreadsheet() async {
    try {
      await _deleteOldSchemas();
      await _deleteOldSpreadsheets();
    } catch (e, stackTrace) {
      log('Error deleting old schemas and spreadsheets: $e');
      log(stackTrace.toString());
    }
  }

  Future<void> _deleteOldSchemas() async {
    CollectionReference schemaRef =
        FirestoreHelper.instance.collectionRef(FsCol.schemas);
    try {
      await schemaRef.get().then((querySnapshot) {
        for (var doc in querySnapshot.docs) {
          TrainerSchema schema =
              TrainerSchema.fromMap(doc.data() as Map<String, dynamic>);
          if (schema.year < DateTime.now().year ||
              (schema.year == DateTime.now().year &&
                  schema.month < DateTime.now().month - 3)) {
            log('Deleting old schema: ${schema.id}');
            doc.reference.delete();
          }
        }
      });
    } catch (e, stackTrace) {
      log('Error deleting old schemas: $e');
      log(stackTrace.toString());
    }
  }

  Future<void> _deleteOldSpreadsheets() async {
    CollectionReference spreadsheetRef =
        FirestoreHelper.instance.collectionRef(FsCol.spreadsheet);
    await spreadsheetRef.get().then((querySnapshot) {
      for (var doc in querySnapshot.docs) {
        FsSpreadsheet spreadsheet =
            FsSpreadsheet.fromMap(doc.data() as Map<String, dynamic>);
        if (spreadsheet.year < DateTime.now().year ||
            (spreadsheet.year == DateTime.now().year &&
                spreadsheet.month < DateTime.now().month - 3)) {
          log('Deleting old spreadsheet: ${spreadsheet.year} ${spreadsheet.month}');
          doc.reference.delete();
        }
      }
    });
  }

  void _sendEmail() async {
    List<Trainer> toTrainers = [p.trainerRobin];
    String html = '<p>Test</p>';
    Dbs.instance.sendEmail(
        toList: toTrainers, ccList: [], subject: 'subject', html: html);
  }

  void _addMetaData() async {
    await _addPlanRankValues();
    await _addTrainingItems();
    await _addSpecialDays();
    await _addTrainingGroups();
  }

  Future<void> _addPlanRankValues() async {
    MetaPlanRankValues planRankValues = p.getPlanRankValues();
    await FirestoreHelper.instance.savePlanRankValues(planRankValues);
  }

  Future<void> _addSpecialDays() async {
    await FirestoreHelper.instance.saveSpecialDays(p.specialDays);
  }

  Future<void> _addTrainingItems() async {
    List<String> items = p.getTrainerItems();
    CollectionReference ref =
        FirestoreHelper.instance.collectionRef(FsCol.metadata);
    var map = {'items': items};
    await ref
        .doc('training_items')
        .set(map)
        .then((val) {})
        .onError((error, stackTrace) {
      lp(error.toString());
    });
  }

  Future<void> _addTrainingGroups() async {
    List<TrainingGroup> groups = p.allTrainingGroups();
    Dbs.instance.saveTrainingGroups(groups);
  }

//-----------------------------
  void _syncTrainerData() {
    wh.pushPage(context, SyncTrainerData(runModus: AppData.instance.runMode));
  }

  String _syncTrainerDataMsg() {
    return AppData.instance.runMode == RunMode.prod
        ? 'PROD: Synchronize Trainer data, download'
        : 'ACC: Synchronize Trainer data upload';
  }

  /*****************************************************  
  
  String _accessCodeHtml(Trainer trainer) {
    String html = '<div>';
    html += 'Hallo ${trainer.firstName()}<br><br>';
    html +=
        'Je kunt vanaf nu verhindering doorgeven via deze url: <b>https://lonutrainingschema.web.app</b> <br>';
    html += 'Je toegangscode is: <b>${trainer.accessCode}</b> <br><br>';
    html += 'Een korte uitleg vind je hier: <br>';
    html +=
        '<b>https://drive.google.com/file/d/1P1VRW5GXnh7jFimqcddL_0VJlvLq3Qrs/view?usp=sharing</b> <br><br>';

    html += 'Gr Robin <br>';
    return '$html</div>';
  }


  // hiermee kun je handmatig een rij toevoegen aan de firebase spreadsheet.
  void _updateFirebase() async {
    FsSpreadsheet? spreadSheet =
        await Dbs.instance.retrieveSpreadsheet(year: 2026, month: 3);

    FsSpreadsheetRow row = FsSpreadsheetRow(
        date: DateTime(2026, 3, 31),
        trainingText: 'Bosloop',
        isExtraRow: false,
        rowCells: ['Merijn', 'Fried', 'Robin', 'Paula', '']);

    if (spreadSheet != null) {
      spreadSheet.rows.add(row);
      Dbs.instance.saveFsSpreadsheet(spreadSheet);
    }
  }
 
  void _updateTrainerSchemas() async {
    List<Trainer> trainers = await Dbs.instance.getAllTrainers();
    for (Trainer trainer in trainers) {
      for (int m = 8; m <= 12; m++) {
        String trainerSchemaId = '${trainer.pk}_2026_$m';

        TrainerSchema schema =
            await Dbs.instance.getTrainerSchema(trainerSchemaId);
        if (schema.id.isNotEmpty) {
          log('Updating schema: $trainerSchemaId');
          Dbs.instance.createOrUpdateTrainerSchemas(schema, updateSchema: true);
        }
      }
    }
  }


  void _sendAccessCodes() async {
    // for (Trainer trainer in _allTrainers()) {
    for (Trainer trainer in p.allTrainers) {
      String html = _accessCodeHtml(trainer);
      Dbs.instance.sendEmail(
          toList: [trainer], ccList: [], subject: 'Toegangscode', html: html);
    }
  }

  void _signUpOrSignIn() async {
    for (Trainer trainer in _allTrainers()) {
      AuthHelper.instance.signUp(
          email: trainer.email,
          password: AppHelper.instance.getAuthPassword(trainer));
    }
  }

  *******************************************************************/
}
