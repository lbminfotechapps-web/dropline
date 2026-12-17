import 'dart:convert';

import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:flutter/material.dart';

Future<Map<String, String>> loadTrades() async {
  final response = await DioClient().client.post(ApiClient.get_trade);
  final data = response.data is String
      ? jsonDecode(response.data as String)
      : response.data;
  if (data is! Map || data['status'] != true || data['result'] is! List) {
    throw const FormatException('Invalid trades response');
  }
  final trades = <String, String>{};
  for (final item in data['result'] as List) {
    if (item is! Map) throw const FormatException('Invalid trade entry');
    final id = item['fld_trade_id']?.toString().trim() ?? '';
    final name = item['fld_trade_name']?.toString().trim() ?? '';
    if (id.isNotEmpty &&
        id != '0' &&
        name.isNotEmpty &&
        !['other', 'others', 'other trade'].contains(name.toLowerCase())) {
      trades[id] = name;
    }
  }
  trades['0'] = 'Other';
  return trades;
}

Future<Set<String>?> showTradeSelection(
  BuildContext context,
  Map<String, String> trades,
  Set<String> current,
) {
  FocusScope.of(context).unfocus();
  final selected = {...current};
  return showDialog<Set<String>>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        backgroundColor: context.surfaceColor(AppColors.surface),
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Select trades',
          style: TextStyle(color: context.foregroundColor(AppColors.textPrimary)),
        ),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final trade in trades.entries)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      trade.value,
                      style: TextStyle(color: context.foregroundColor(AppColors.textPrimary)),
                    ),
                    activeColor: context.accentColor(AppColors.primary),
                    checkColor: WhiteAppTheme.isEnabled(context)
                        ? Colors.white
                        : AppColors.primaryText,
                    side: BorderSide(color: context.mutedColor(AppColors.textSecondary)),
                    value: selected.contains(trade.key),
                    onChanged: (checked) => setDialogState(() {
                      if (checked == true) {
                        selected.add(trade.key);
                      } else {
                        selected.remove(trade.key);
                      }
                    }),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(foregroundColor: context.mutedColor(AppColors.textSecondary)),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, selected),
            style: TextButton.styleFrom(foregroundColor: context.accentColor(AppColors.primary)),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );
}
