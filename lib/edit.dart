import 'package:flutter/material.dart';
import 'model.dart';

class EditPage extends StatefulWidget {
  const EditPage(this.old, {super.key});
  final Sub? old;
  @override
  State<EditPage> createState() => _EditState();
}

class _EditState extends State<EditPage> {
  final form = GlobalKey<FormState>();
  late final o = widget.old;
  late final name = TextEditingController(text: o?.name);
  late final category = TextEditingController(text: o?.category ?? 'Entertainment');
  late final price = TextEditingController(text: o?.price.toString());
  late String service = o?.service ?? 'Custom';
  late String currency = o?.currency ?? 'USD';
  late String cycle = o?.cycle ?? 'Monthly';
  late bool trial = o?.trial ?? false;
  late DateTime date = o?.date ?? DateTime.now().add(const Duration(days: 7));

  double? parsePrice(String v) => double.tryParse(v.trim().replaceAll(',', '.'));

  Future<void> pickDate() async {
    final d = await showDatePicker(
        context: context, initialDate: date,
        firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date));
    if (t == null) return;
    setState(() => date = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Widget drop(String label, String value, Iterable<String> items, ValueChanged<String> set) =>
      DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(labelText: label),
        items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
        onChanged: (v) => setState(() => set(v!)),
      );

  Widget field(String label, TextEditingController c,
          [String? Function(String)? check, TextInputType? type]) =>
      TextFormField(
        controller: c,
        keyboardType: type,
        decoration: InputDecoration(labelText: label),
        validator: (v) => check != null ? check(v!) : (v!.trim().isEmpty ? 'Required' : null),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(o == null ? 'Add' : 'Edit')),
        body: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              drop('Service', service, services.keys, (v) {
                service = v;
                if (v != 'Custom') name.text = v;
              }),
              field('Name', name),
              field('Category', category),
              field('Price', price, (v) => (parsePrice(v) ?? -1) < 0 ? 'Enter a valid price' : null,
                  const TextInputType.numberWithOptions(decimal: true)),
              drop('Currency', currency, currencies, (v) => currency = v),
              drop('Billing cycle', cycle, cycles, (v) => cycle = v),
              SwitchListTile(
                  title: const Text('Free trial'),
                  value: trial,
                  onChanged: (v) => setState(() => trial = v)),
              ListTile(
                  title: Text(trial ? 'Trial ends' : 'Next renewal'),
                  subtitle: Text('${MaterialLocalizations.of(context).formatMediumDate(date)}, '
                      '${TimeOfDay.fromDateTime(date).format(context)}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: pickDate),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  if (!form.currentState!.validate()) return;
                  Navigator.pop(context, Sub(
                      o?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                      name.text.trim(), service, category.text.trim(),
                      parsePrice(price.text)!, currency, cycle, date, trial));
                },
                child: const Text('Save'),
              ),
            ]),
          ),
        ),
      );
}
