import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart' as drift;
import '../../core/database/app_database.dart';
import 'bloc/suppliers_bloc.dart';

class SupplierFormPage extends StatefulWidget {
  final Supplier? supplier;
  const SupplierFormPage({super.key, this.supplier});

  @override
  State<SupplierFormPage> createState() => _SupplierFormPageState();
}

class _SupplierFormPageState extends State<SupplierFormPage> {
  late TextEditingController nameCtrl;
  late TextEditingController phoneCtrl;
  late TextEditingController taxCtrl;
  late TextEditingController addressCtrl;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.supplier?.name);
    phoneCtrl = TextEditingController(text: widget.supplier?.phone);
    taxCtrl = TextEditingController(text: widget.supplier?.taxNumber);
    addressCtrl = TextEditingController(text: widget.supplier?.address);
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    taxCtrl.dispose();
    addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.supplier == null ? 'إضافة مورد جديد' : 'تعديل بيانات المورد'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Card(
                elevation: 0,
                color: Colors.grey[50],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey[200]!),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'اسم المورد *',
                          prefixIcon: Icon(Icons.business),
                        ),
                        validator: (v) => v!.isEmpty ? 'الاسم مطلوب' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: phoneCtrl,
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف',
                          prefixIcon: Icon(Icons.phone),
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: taxCtrl,
                        decoration: const InputDecoration(
                          labelText: 'الرقم الضريبي',
                          prefixIcon: Icon(Icons.description),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'العنوان',
                          prefixIcon: Icon(Icons.location_on),
                        ),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text('حفظ البيانات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      if (widget.supplier == null) {
        context.read<SuppliersBloc>().add(AddSupplier(
          name: nameCtrl.text,
          phone: phoneCtrl.text,
          taxNumber: taxCtrl.text,
          address: addressCtrl.text,
        ));
      } else {
        context.read<SuppliersBloc>().add(UpdateSupplier(
          widget.supplier!.copyWith(
            name: nameCtrl.text,
            phone: drift.Value(phoneCtrl.text),
            taxNumber: drift.Value(taxCtrl.text),
            address: drift.Value(addressCtrl.text),
          ),
        ));
      }
      Navigator.pop(context);
    }
  }
}
