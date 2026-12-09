import 'package:material_ui/material_ui.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/service/dbs.dart';
import 'package:rooster/util/app_mixin.dart';

class ManageTrainingItems extends StatefulWidget {
  const ManageTrainingItems({super.key});

  @override
  State<ManageTrainingItems> createState() => _ManageTrainingItemsState();
}

class _ManageTrainingItemsState extends State<ManageTrainingItems>
    with AppMixin {
  final List<String> _items = [];

  @override
  void initState() {
    _items.clear();
    _items.addAll(AppData.instance.trainingItems);
    super.initState();
  }

  Future<String?> _showItemDialog({String? initialValue}) async {
    final controller = TextEditingController(text: initialValue ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
            initialValue == null ? 'Voeg training toe' : 'Pas training aan'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Item name'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _addItem() async {
    final value = await _showItemDialog();
    if (!mounted || value == null || value.isEmpty) return;
    setState(() => _items.add(value));
  }

  Future<void> _editItem(int index) async {
    final value = await _showItemDialog(initialValue: _items[index]);
    if (!mounted || value == null || value.isEmpty) return;
    setState(() => _items[index] = value);
  }

  void _deleteItem(int index) {
    setState(() => _items.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: wh.adminPageAppBar(context, 'Beheer lijst met trainingen'),
      body: _items.isEmpty
          ? const Center(child: Text('Lijst met trainingen is nog leeg'))
          : Column(
              children: [
                Expanded(child: _buildListView()),
                wh.verSpace(10),
                OutlinedButton(
                    onPressed: _addItem,
                    child: const Text('Voeg training toe')),
              ],
            ),
      floatingActionButton: _buildFloatFab(),
    );
  }

  FloatingActionButton? _buildFloatFab() {
    return wh.buildAnimatedFab(
        showFab: _isDirty(), onPressed: _saveTrainingItems);
  }

  bool _isDirty() {
    List<String> oldItems = [];
    oldItems.addAll(AppData.instance.trainingItems);
    if (oldItems.length != _items.length) return true;
    for (var i = 0; i < oldItems.length; i++) {
      if (oldItems[i] != _items[i]) return true;
    }
    return false;
  }

  Future<void> _saveTrainingItems() async {
    await Dbs.instance.updateTrainingItems(_items);
    setState(() {
      AppData.instance.trainingItems.clear();
      AppData.instance.trainingItems.addAll(_items);
    });
  }

  SizedBox _buildListView() {
    return SizedBox(
      width: 450,
      child: ListView.builder(
        itemExtent: 32,
        itemCount: _items.length,
        itemBuilder: (context, index) => ListTile(
          title: Text(_items[index]),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit),
                onPressed: () => _editItem(index),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete),
                onPressed: () => _deleteItem(index),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
