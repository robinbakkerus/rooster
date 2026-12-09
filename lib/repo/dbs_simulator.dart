import 'package:rooster/data/app_data.dart';
import 'package:rooster/data/populate_data.dart' as p;
import 'package:rooster/model/app_models.dart';
// ignore: depend_on_referenced_packages
import 'package:collection/collection.dart';
import 'package:rooster/service/dbs.dart';
import 'package:rooster/util/app_mixin.dart';

class Simulator with AppMixin implements Dbs {
  Simulator._();
  static final Simulator instance = Simulator._();

  @override
  Future<Trainer> createOrUpdateTrainer(Trainer trainer) async {
    return trainer;
  }

  @override
  Future<bool> createOrUpdateTrainerSchemas(TrainerSchema trainerSchemas,
      {required bool updateSchema}) async {
    return true;
  }

  @override
  Future<Trainer> findTrainerByAccessCode(String accessCode) async {
    Trainer? trainer =
        p.allTrainers.firstWhereOrNull((e) => e.accessCode == accessCode);
    return trainer ?? Trainer.empty();
  }

  @override
  Future<List<Trainer>> getAllTrainers() async {
    return p.allTrainers;
  }

  @override
  Future<MetaPlanRankValues> getApplyPlanRankValues() async {
    return p.getPlanRankValues();
  }

  @override
  Future<DateTime> getLastFinalSpreadsheetDate() async {
    return DateTime.now();
  }

  @override
  Future<Trainer?> getTrainerByPk(String trainerPk) async {
    Trainer? trainer = p.allTrainers.firstWhereOrNull((e) => e.pk == trainerPk);
    return trainer ?? Trainer.empty();
  }

  @override
  Future<TrainerSchema> getTrainerSchema(String trainerSchemaId) async {
    return p.trainerSchemasRobin; //todo
  }

  @override
  Future<List<String>> getTrainingItems() async {
    return p.getTrainerItems();
  }

  @override
  Future<FsSpreadsheet?> retrieveSpreadsheet(
      {required int year, required int month}) async {
    FsSpreadsheet? fsSpreadsheet = p.allFsSpreadsheets
        .firstWhereOrNull((e) => e.month == month && e.year == year);
    return fsSpreadsheet ??
        FsSpreadsheet(
            year: AppData.instance.getActiveYear(),
            month: AppData.instance.getActiveMonth(),
            rows: [],
            isFinal: false);
  }

  @override
  Future<void> saveFsSpreadsheet(FsSpreadsheet fsSpreadsheet) async {
    return;
  }

  @override
  Future<bool> sendEmail(
      {required List<Trainer> toList,
      required List<Trainer> ccList,
      required String subject,
      required String html}) async {
    return true;
  }

  @override
  Future<void> saveTrainingGroups(List<TrainingGroup> trainingGroups) async {}

  @override
  Future<List<TrainingGroup>> getTrainingGroups() async {
    return p.allTrainingGroups();
  }

  @override
  Future<void> savePlanRankValues(MetaPlanRankValues planRankValues) async {}

  @override
  Future<void> saveSpecialDays(SpecialDays specialDays) async {}

  @override
  Future<void> importTrainerData(List<Map<String, dynamic>> trainers,
      List<Map<String, dynamic>> schemas) async {
    return;
  }

  @override
  Future<SpecialDays> getSpecialsDays() async {
    return SpecialDays(
        excludeDays: [],
        summerPeriod: SpecialPeriod.empty(),
        startersGroup: SpecialPeriod.empty());
  }

  @override
  Future<void> deleteTrainer(Trainer trainer) async {
    p.allTrainers.removeWhere((item) => item.pk == trainer.pk);
  }

  @override
  Future<void> updateTrainingItems(List<String> trainingItems) async {
    return;
  }
}
