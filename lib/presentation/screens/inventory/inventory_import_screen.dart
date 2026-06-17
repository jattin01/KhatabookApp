import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hisabwalla/app/themes/app_colors.dart';
import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/app/themes/app_text_styles.dart';
import 'package:hisabwalla/core/constants/api_endpoints.dart';
import 'package:hisabwalla/core/network/dio_client.dart';
import 'package:hisabwalla/injection/injection_container.dart';
import 'package:hisabwalla/presentation/blocs/inventory/inventory_bloc.dart';
import 'package:path_provider/path_provider.dart';

// ── Result models (parsed from API response) ─────────────────────────────────

class _ImportRow {
  const _ImportRow({
    required this.row,
    required this.productName,
    required this.status,
    this.reason,
  });

  final int row;
  final String productName;
  final String status; // "imported" | "updated" | "skipped"
  final String? reason;

  factory _ImportRow.fromJson(Map<String, dynamic> json) => _ImportRow(
        row: json['row'] as int,
        productName: json['product_name'] as String,
        status: json['status'] as String,
        reason: json['reason'] as String?,
      );
}

class _ImportSummary {
  const _ImportSummary({
    required this.totalRows,
    required this.imported,
    required this.updated,
    required this.skipped,
    required this.rows,
  });

  final int totalRows;
  final int imported;
  final int updated;
  final int skipped;
  final List<_ImportRow> rows;

  factory _ImportSummary.fromJson(Map<String, dynamic> json) => _ImportSummary(
        totalRows: json['total_rows'] as int,
        imported: json['imported'] as int,
        updated: json['updated'] as int,
        skipped: json['skipped'] as int,
        rows: (json['rows'] as List<dynamic>)
            .map((dynamic e) => _ImportRow.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}

// ── Screen ────────────────────────────────────────────────────────────────────

class InventoryImportScreen extends StatefulWidget {
  const InventoryImportScreen({super.key});

  @override
  State<InventoryImportScreen> createState() => _InventoryImportScreenState();
}

class _InventoryImportScreenState extends State<InventoryImportScreen> {
  PlatformFile? _pickedFile;
  bool _uploading = false;
  _ImportSummary? _result;
  String? _error;

  static const String _sampleCsv =
      'product_name,quantity,unit,last_purchase_price,last_sale_price,category\n'
      'Rice (Basmati),50,kg,60,80,grocery\n'
      'Sugar,30,kg,42,50,grocery\n'
      'Sunflower Oil,20,litre,110,130,grocery\n'
      'Toor Dal,25,kg,90,110,dal\n'
      'Wheat Flour (Atta),40,kg,35,45,grocery\n'
      'Salt,15,kg,15,20,grocery\n'
      'Tea Leaves,10,kg,250,320,beverage\n'
      'Milk (Packet),60,litre,55,60,dairy\n'
      'Soap Bar,100,piece,20,28,personal care\n'
      'Pen,200,piece,5,10,stationery\n';

  Future<void> _downloadSample() async {
    try {
      final Directory dir = Platform.isAndroid
          ? (await getExternalStorageDirectory() ??
              await getApplicationDocumentsDirectory())
          : await getApplicationDocumentsDirectory();

      final String path = '${dir.path}/inventory_sample.csv';
      await File(path).writeAsString(_sampleCsv);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sample saved to:\n$path'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(label: 'OK', onPressed: () {}),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save sample file.')),
        );
      }
    }
  }

  Future<void> _pickFile() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['xlsx', 'csv'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    setState(() {
      _pickedFile = result.files.first;
      _result = null;
      _error = null;
    });
  }

  Future<void> _upload() async {
    final PlatformFile? file = _pickedFile;
    if (file == null || file.bytes == null) return;

    setState(() {
      _uploading = true;
      _error = null;
      _result = null;
    });

    try {
      final FormData form = FormData.fromMap(<String, dynamic>{
        'file': MultipartFile.fromBytes(
          file.bytes!,
          filename: file.name,
        ),
      });

      final Response<Map<String, dynamic>> response = await getIt<DioClient>()
          .dio
          .post<Map<String, dynamic>>(ApiEndpoints.inventoryImport, data: form);

      final _ImportSummary summary =
          _ImportSummary.fromJson(response.data!);

      setState(() => _result = summary);

      if (mounted) {
        context
            .read<InventoryBloc>()
            .add(const InventoryRefreshed());
      }
    } on DioException catch (e) {
      setState(() => _error =
          (e.response?.data as Map?)?['detail'] as String? ??
              'Upload failed. Please try again.');
    } catch (_) {
      setState(() => _error = 'Something went wrong. Please try again.');
    } finally {
      setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import Inventory')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.pagePadding),
        children: <Widget>[
          _InstructionCard(),
          const SizedBox(height: AppDimensions.spaceSM),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _downloadSample,
              icon: const Icon(Icons.download_outlined, size: 18),
              label: const Text('Download Sample File'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          _FilePicker(
            file: _pickedFile,
            onPick: _pickFile,
          ),
          if (_pickedFile != null) ...<Widget>[
            const SizedBox(height: AppDimensions.spaceLG),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _uploading ? null : _upload,
                icon: _uploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(_uploading ? 'Uploading…' : 'Upload & Import'),
              ),
            ),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: AppDimensions.spaceLG),
            _ErrorBanner(message: _error!),
          ],
          if (_result != null) ...<Widget>[
            const SizedBox(height: AppDimensions.spaceLG),
            _ResultCard(summary: _result!),
          ],
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _InstructionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primaryLight,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                const SizedBox(width: AppDimensions.spaceSM),
                Text('How to prepare your file',
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    )),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceMD),
            Text(
              'Create an Excel (.xlsx) or CSV file with these columns:',
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            _ColRow(name: 'product_name', required: true, hint: 'Rice, Sugar, Oil…'),
            _ColRow(name: 'quantity', required: false, hint: '50, 100…'),
            _ColRow(name: 'unit', required: false, hint: 'kg, piece, litre…'),
            _ColRow(name: 'last_purchase_price', required: false, hint: '40'),
            _ColRow(name: 'last_sale_price', required: false, hint: '55'),
            _ColRow(name: 'category', required: false, hint: 'grocery, dairy…'),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              'If a product already exists, its data will be updated.',
              style: AppTextStyles.bodyMuted.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColRow extends StatelessWidget {
  const _ColRow({
    required this.name,
    required this.required,
    required this.hint,
  });

  final String name;
  final bool required;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: <Widget>[
          Text(
            name,
            style: AppTextStyles.body.copyWith(
              fontFamily: 'monospace',
              fontSize: 12,
              color: AppColors.primary,
            ),
          ),
          if (required)
            Text(' *',
                style: AppTextStyles.body.copyWith(
                    color: AppColors.error, fontSize: 12)),
          const Spacer(),
          Text(
            hint,
            style: AppTextStyles.bodyMuted.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FilePicker extends StatelessWidget {
  const _FilePicker({required this.file, required this.onPick});

  final PlatformFile? file;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        decoration: BoxDecoration(
          border: Border.all(
            color: file != null ? AppColors.primary : AppColors.border,
            width: file != null ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        ),
        child: Column(
          children: <Widget>[
            Icon(
              file != null
                  ? Icons.description_outlined
                  : Icons.upload_file_outlined,
              size: 40,
              color:
                  file != null ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              file != null ? file!.name : 'Tap to select .xlsx or .csv file',
              style: AppTextStyles.body.copyWith(
                color: file != null ? AppColors.primary : AppColors.textMuted,
                fontWeight:
                    file != null ? FontWeight.w600 : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
            if (file != null && file!.size > 0) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                _formatSize(file!.size),
                style: AppTextStyles.bodyMuted.copyWith(fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(message,
                style: AppTextStyles.body.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.summary});

  final _ImportSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Stats row
        Row(
          children: <Widget>[
            _StatChip(
                label: 'Imported',
                count: summary.imported,
                color: Colors.green),
            const SizedBox(width: AppDimensions.spaceSM),
            _StatChip(
                label: 'Updated',
                count: summary.updated,
                color: AppColors.primary),
            const SizedBox(width: AppDimensions.spaceSM),
            _StatChip(
                label: 'Skipped',
                count: summary.skipped,
                color: AppColors.textMuted),
          ],
        ),
        const SizedBox(height: AppDimensions.spaceLG),
        Text('Row details', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: AppDimensions.spaceSM),
        // Row results
        Card(
          child: Column(
            children: <Widget>[
              for (int i = 0; i < summary.rows.length; i++) ...<Widget>[
                _RowTile(row: summary.rows[i]),
                if (i < summary.rows.length - 1)
                  const Divider(height: 1, indent: 16),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.spaceMD,
            horizontal: AppDimensions.spaceSM),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(AppDimensions.radiusSM),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: <Widget>[
            Text(
              '$count',
              style: AppTextStyles.headline
                  .copyWith(color: color, fontSize: 22),
            ),
            Text(label,
                style:
                    AppTextStyles.bodyMuted.copyWith(color: color, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.row});

  final _ImportRow row;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (row.status) {
      'imported' => Colors.green,
      'updated' => AppColors.primary,
      _ => AppColors.textMuted,
    };
    final IconData icon = switch (row.status) {
      'imported' => Icons.add_circle_outline,
      'updated' => Icons.edit_outlined,
      _ => Icons.remove_circle_outline,
    };

    return ListTile(
      dense: true,
      leading: Icon(icon, color: color, size: 20),
      title: Text(row.productName, style: AppTextStyles.body),
      subtitle: row.reason != null
          ? Text(row.reason!, style: AppTextStyles.bodyMuted.copyWith(fontSize: 12))
          : null,
      trailing: Text(
        row.status,
        style: AppTextStyles.bodyMuted
            .copyWith(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
