import 'package:material_ui/material_ui.dart';
import 'package:rooster/admin_pages/manage_trainers.dart';
import 'package:rooster/admin_pages/manage_training_items.dart';
import 'package:rooster/admin_pages/manage_special_days.dart';
import 'package:rooster/util/app_mixin.dart';

class SupervisorPage extends StatefulWidget {
  const SupervisorPage({super.key});

  @override
  State<SupervisorPage> createState() => _SupervisorPageState();
}

class _SupervisorPageState extends State<SupervisorPage> with AppMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: wh.adminPageAppBar(context, 'Admin page'),
      body: Center(
        child: Column(
          children: [
            wh.verSpace(10),
            OutlinedButton(
                onPressed: _manageSpecialDays,
                child: const Text('Beheer vakantiedagen/periodes')),
            OutlinedButton(
                onPressed: _manageTrainers,
                child: const Text('Beheer trainers')),
            OutlinedButton(
                onPressed: _manageTrainingItems,
                child: const Text('Beheer training items')),
            wh.verSpace(10),
            wh.popPageButton(context),
          ],
        ),
      ),
    );
  }

  //------------------ private -------------------------

  //-----------------------------
  void _manageSpecialDays() async {
    wh.pushPage(context, const ManageSpecialDaysPage());
  }

  //-----------------------------
  void _manageTrainers() async {
    wh.pushPage(context, const ManageTrainers());
  }

  //-----------------------------
  void _manageTrainingItems() async {
    wh.pushPage(context, const ManageTrainingItems());
  }
}
