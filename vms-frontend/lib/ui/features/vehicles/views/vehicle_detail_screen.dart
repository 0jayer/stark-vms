import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../data/models/maintenance_record.dart';
import '../../../../data/models/vehicle.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/vehicle_detail_view_model.dart';

/// Screen showing vehicle details and its maintenance history with add/edit/delete.
class VehicleDetailScreen extends StatefulWidget {
  const VehicleDetailScreen({
    super.key,
    required this.vehicleId,
    required this.viewModel,
  });

  final String vehicleId;
  final VehicleDetailViewModel viewModel;

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  VehicleDetailViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.loadDetails(widget.vehicleId);
    });
  }

  Future<void> _openRecordDialog({MaintenanceRecord? existing}) async {
    _viewModel.clearRecordErrors();
    final saved = await showDialog<MaintenanceRecord>(
      context: context,
      builder: (_) => _MaintenanceRecordDialog(
        viewModel: _viewModel,
        vehicleId: _viewModel.vehicle!.id,
        vehicleNumber: _viewModel.vehicle!.vehicleNumber,
        existing: existing,
      ),
    );

    if (saved == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existing != null
              ? 'Maintenance record updated'
              : 'Maintenance record added',
        ),
        backgroundColor: AppTheme.deepBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleDeleteRecord(MaintenanceRecord record) async {
    final confirmed = await showConfirmDeleteEntityDialog(
      context: context,
      message:
          'Are you sure you want to delete the "${record.maintenanceType}" record from ${MaintenanceRecord.formatDate(record.serviceDate)}?',
      confirmLabel: 'Delete Record',
    );
    if (confirmed != true || !mounted) return;

    final err = await _viewModel.deleteRecord(record.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Maintenance record deleted'),
        backgroundColor: err != null ? AppTheme.errorRed : AppTheme.deepBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _infoItem(String label, String value) {
    return SizedBox(
      width: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.deepBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleOverview(Vehicle v) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Vehicle Overview',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepBlue,
                  ),
                ),
                StatusBadge(status: v.status),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                _infoItem('Vehicle Number', v.vehicleNumber),
                _infoItem('Company', v.company),
                _infoItem('Type', v.type),
                _infoItem('Brand & Model', '${v.brand} ${v.model}'),
                _infoItem('Assigned Driver', v.driverName ?? 'Unassigned'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMaintenanceSection(List<MaintenanceRecord> records) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Maintenance History',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepBlue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${records.length} record(s) • Total cost: \$${_viewModel.totalMaintenanceCost.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => _openRecordDialog(),
                  icon: const Icon(Icons.build_outlined, size: 18),
                  label: const Text('Add Maintenance Record'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (records.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.handyman_outlined,
                        size: 40,
                        color: AppTheme.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No maintenance records yet',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.deepBlue,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Click "Add Maintenance Record" above to log service history.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: constraints.maxWidth),
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Service Date')),
                          DataColumn(label: Text('Type')),
                          DataColumn(label: Text('Cost')),
                          DataColumn(label: Text('Workshop')),
                          DataColumn(label: Text('Notes')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: records.map((r) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(MaintenanceRecord.formatDate(r.serviceDate)),
                              ),
                              DataCell(
                                Text(
                                  r.maintenanceType,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.deepBlue,
                                  ),
                                ),
                              ),
                              DataCell(Text('\$${r.cost.toStringAsFixed(2)}')),
                              DataCell(Text(r.workshop)),
                              DataCell(
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 240),
                                  child: Text(
                                    r.notes?.isNotEmpty == true ? r.notes! : '—',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppTheme.corporateBlue,
                                      ),
                                      tooltip: 'Edit record',
                                      onPressed: () =>
                                          _openRecordDialog(existing: r),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: AppTheme.errorRed,
                                      ),
                                      tooltip: 'Delete record',
                                      onPressed: () => _handleDeleteRecord(r),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final v = _viewModel.vehicle;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: v != null ? 'Vehicle ${v.vehicleNumber}' : 'Vehicle Details',
                subtitle: 'Inspect vehicle specifications and maintenance history.',
                onBack: () => context.go('/vehicles'),
                action: v != null
                    ? OutlinedButton.icon(
                        onPressed: () => context.go('/vehicles/edit/${v.id}'),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit Vehicle'),
                      )
                    : null,
              ),
              if (_viewModel.isLoading)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_viewModel.errorMessage != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Text(
                          _viewModel.errorMessage!,
                          style: const TextStyle(color: AppTheme.errorRed),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => _viewModel.loadDetails(widget.vehicleId),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (v != null) ...[
                _buildVehicleOverview(v),
                const SizedBox(height: 20),
                _buildMaintenanceSection(_viewModel.records),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MaintenanceRecordDialog extends StatefulWidget {
  const _MaintenanceRecordDialog({
    required this.viewModel,
    required this.vehicleId,
    required this.vehicleNumber,
    this.existing,
  });

  final VehicleDetailViewModel viewModel;
  final int vehicleId;
  final String vehicleNumber;
  final MaintenanceRecord? existing;

  @override
  State<_MaintenanceRecordDialog> createState() =>
      _MaintenanceRecordDialogState();
}

class _MaintenanceRecordDialogState extends State<_MaintenanceRecordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dateController;
  late final TextEditingController _typeController;
  late final TextEditingController _costController;
  late final TextEditingController _workshopController;
  late final TextEditingController _notesController;
  late DateTime _selectedDate;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _selectedDate = e?.serviceDate ?? DateTime.now();
    _dateController = TextEditingController(
      text: MaintenanceRecord.formatDate(_selectedDate),
    );
    _typeController = TextEditingController(text: e?.maintenanceType ?? '');
    _costController = TextEditingController(
      text: e != null ? e.cost.toStringAsFixed(2) : '',
    );
    _workshopController = TextEditingController(text: e?.workshop ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    _dateController.dispose();
    _typeController.dispose();
    _costController.dispose();
    _workshopController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
      _dateController.text = MaintenanceRecord.formatDate(picked);
    });
  }

  Future<void> _submit() async {
    widget.viewModel.clearRecordErrors();
    if (!_formKey.currentState!.validate()) return;

    final notesText = _notesController.text.trim();
    final record = MaintenanceRecord(
      id: widget.existing?.id ?? 0,
      vehicleId: widget.vehicleId,
      vehicleNumber: widget.vehicleNumber,
      serviceDate: _selectedDate,
      maintenanceType: _typeController.text.trim(),
      cost: double.parse(_costController.text.trim()),
      workshop: _workshopController.text.trim(),
      notes: notesText.isEmpty ? null : notesText,
    );

    final saved = await widget.viewModel.saveRecord(
      isEditing: _isEditing,
      record: record,
    );

    if (!mounted) return;
    if (saved != null) {
      Navigator.of(context).pop(saved);
    } else if (widget.viewModel.recordServerErrors.isNotEmpty) {
      _formKey.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final saving = widget.viewModel.isSavingRecord;
        final errors = widget.viewModel.recordServerErrors;

        return AlertDialog(
          title: Text(
            _isEditing ? 'Edit Maintenance Record' : 'Add Maintenance Record',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.deepBlue,
            ),
          ),
          content: SizedBox(
            width: 460,
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.viewModel.recordFormError != null) ...[
                      Text(
                        widget.viewModel.recordFormError!,
                        style: const TextStyle(
                          color: AppTheme.errorRed,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      enabled: !saving,
                      onTap: saving ? null : _pickDate,
                      decoration: const InputDecoration(
                        labelText: 'Service Date *',
                        prefixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                      ),
                      validator: (_) => errors['serviceDate'],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _typeController,
                      enabled: !saving,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: 'Maintenance Type *',
                        hintText: 'e.g. Oil Change, Tire Replacement',
                        prefixIcon: Icon(Icons.build_outlined, size: 20),
                        counterText: '',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter the maintenance type';
                        }
                        return errors['maintenanceType'];
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _costController,
                      enabled: !saving,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Cost *',
                        hintText: 'e.g. 150.00',
                        prefixIcon: Icon(Icons.attach_money, size: 20),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter the cost';
                        }
                        final parsed = double.tryParse(val.trim());
                        if (parsed == null || parsed < 0) {
                          return 'Enter a valid non-negative amount';
                        }
                        return errors['cost'];
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _workshopController,
                      enabled: !saving,
                      maxLength: 150,
                      decoration: const InputDecoration(
                        labelText: 'Workshop / Vendor *',
                        hintText: 'e.g. Apex Auto Service',
                        prefixIcon: Icon(Icons.store_outlined, size: 20),
                        counterText: '',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter the workshop name';
                        }
                        return errors['workshop'];
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _notesController,
                      enabled: !saving,
                      maxLines: 2,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Notes',
                        hintText: 'Optional service details',
                        prefixIcon: Icon(Icons.notes_outlined, size: 20),
                      ),
                      validator: (_) => errors['notes'],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: saving ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving ? null : _submit,
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEditing ? 'Save Changes' : 'Add Record'),
            ),
          ],
        );
      },
    );
  }
}

