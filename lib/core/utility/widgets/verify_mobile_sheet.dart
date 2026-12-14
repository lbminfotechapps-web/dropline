import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../api_constant/api_client.dart';
import '../../di/global_di.dart';
import '../../theme/app_theme.dart';

typedef VerifiedRecipient = ({String userId, String mobile, String name});

Future<VerifiedRecipient?> verifyMobileForShare(BuildContext context) {
  return showModalBottomSheet<VerifiedRecipient>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.backgroundColor(const Color(0xFF1E3040)),
    builder: (_) => const _VerifyMobileSheet(),
  );
}

class _VerifyMobileSheet extends StatefulWidget {
  const _VerifyMobileSheet();

  @override
  State<_VerifyMobileSheet> createState() => _VerifyMobileSheetState();
}

class _VerifyMobileSheetState extends State<_VerifyMobileSheet> {
  final _mobile = TextEditingController();
  bool _checking = false;
  VerifiedRecipient? _recipient;
  String? _error;

  @override
  void dispose() {
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_checking) return;
    final number = _mobile.text.replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(number)) {
      setState(() => _error = 'Enter a valid mobile number');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final response = await sl<Dio>().post(
        ApiClient.verifyMobileNo,
        data: FormData.fromMap({'mobile_no': number}),
      );
      if (!mounted) return;
      final data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      final result = data is Map && data['status'] == true
          ? data['result']
          : null;
      if (result is List) {
        for (final user in result.whereType<Map>()) {
          final mobile = user['fld_mobile_no']?.toString().replaceAll(
            RegExp(r'\D'),
            '',
          );
          if (mobile == number.replaceFirst('+', '') &&
              (user['fld_user_id']?.toString().trim() ?? '').isNotEmpty &&
              user['fld_isdeleted']?.toString() != '1') {
            _recipient = (
              userId: user['fld_user_id'].toString().trim(),
              mobile: user['fld_mobile_no'].toString().trim(),
              name: user['fld_name']?.toString().trim() ?? '',
            );
            break;
          }
        }
      }
      if (_recipient == null) {
        _error = 'No matching account found. Check the number.';
      }
    } catch (_) {
      _error = 'Unable to verify this number. Please try again.';
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.foregroundColor(Colors.white);
    final accent = context.accentColor(const Color(0xFFC7F47D));
    final verified = _recipient != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Verify mobile number',
                    style: TextStyle(
                      color: text,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: text),
                  tooltip: 'Close',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _mobile,
              readOnly: _checking,
              keyboardType: TextInputType.phone,
              style: TextStyle(color: text),
              onChanged: (_) => setState(() {
                _recipient = null;
                _error = null;
              }),
              onSubmitted: (_) {
                if (!verified) _verify();
              },
              decoration: InputDecoration(
                labelText: 'Mobile number',
                labelStyle: TextStyle(color: text),
                border: const OutlineInputBorder(),
                errorText: _error,
                errorMaxLines: 2,
                suffixIcon: verified
                    ? Icon(Icons.check_circle, color: accent)
                    : TextButton(
                        onPressed: _checking ? null : _verify,
                        child: Text(
                          _checking ? 'Checking…' : 'Verify',
                          style: TextStyle(color: accent),
                        ),
                      ),
              ),
            ),
            if (verified) ...[
              const SizedBox(height: 14),
              Text(
                _recipient!.name.isEmpty ? 'Number verified' : _recipient!.name,
                style: TextStyle(color: text, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Share the selected details with this account.',
                style: TextStyle(color: text),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: context.backgroundColor(
                  const Color(0xFF1E3040),
                ),
              ),
              onPressed: verified && !_checking
                  ? () => Navigator.pop(context, _recipient)
                  : null,
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share'),
            ),
          ],
        ),
      ),
    );
  }
}
