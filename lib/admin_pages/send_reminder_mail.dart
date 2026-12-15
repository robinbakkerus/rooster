import 'package:material_ui/material_ui.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/model/app_models.dart';
import 'package:rooster/service/dbs.dart';
import 'package:rooster/util/app_mixin.dart';
import 'package:rooster/util/spreadsheet_generator.dart';

class SendReminderMail extends StatefulWidget {
  const SendReminderMail({super.key});

  @override
  State<SendReminderMail> createState() => _SendReminderMailState();
}

const reminderSubject = 'Reminder, schema invullen aub';
const mailTemplate = '''Hallo %naam% <br><br>\n\n'''
    '''Zou je het schema in willen vullen? <br>\n'''
    '''Ik wil het namelijk snel definitief maken.<br><br>\n\n'''
    '''<i>Groetjes Jeroen</i>''';

class _SendReminderMailState extends State<SendReminderMail> with AppMixin {
  final TextEditingController _templateController =
      TextEditingController(text: mailTemplate);

  // this list contains all Trainers who did not enter his/her schema yet.
  final List<Trainer> _trainers = [];
  bool _isSending = false;
  String _message = '';

  @override
  void initState() {
    super.initState();
    _trainers.clear();
    for (Trainer trainer in AppData.instance.getAllTrainers()) {
      TrainerSchema trainerSchemas =
          SpreadsheetGenerator.instance.getSchemaFromAllTrainerData(trainer);
      if (trainerSchemas.isEmpty()) {
        _trainers.add(trainer);
      }
    }
  }

  @override
  void dispose() {
    _templateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: wh.adminPageAppBar(context, 'Stuur reminder'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trainers die het schema nog niet hebben ingevuld',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: _trainers.isEmpty
                  ? const Center(
                      child: Text(
                          'Er zijn geen trainers aan wie een reminder moet worden verstuurd'))
                  : ListView.builder(
                      itemCount: _trainers.length,
                      itemBuilder: (context, index) {
                        return Text(_trainers[index].firstName());
                      },
                    ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _templateController,
              minLines: 8,
              maxLines: 12,
              decoration: const InputDecoration(
                labelText: 'Mail template',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _trainers.isEmpty || _isSending ? null : _sendMails,
              child: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send reminder mails'),
            ),
            const SizedBox(height: 16),
            Text(_message),
          ],
        ),
      ),
    );
  }

  // Sends reminder mails using the current template.
  Future<void> _sendMails() async {
    if (_trainers.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
      _message = '';
    });

    try {
      for (Trainer trainer in _trainers) {
        String html = _templateController.text;
        html = html.replaceAll('%naam%', trainer.firstName());
        await _onDoSendEmail(trainer: trainer, html: html);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder mails sent.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to send reminder mails.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
          _message = 'Met succces ${_trainers.length} mail verstuurd';
        });
      }
    }
  }

  Future<void> _onDoSendEmail(
      {required Trainer trainer, required String html}) async {
    List<Trainer> ccList = [AppData.instance.getTrainer()];
    Dbs.instance.sendEmail(
        toList: [trainer],
        ccList: ccList,
        subject: reminderSubject,
        html: html);
  }
}
