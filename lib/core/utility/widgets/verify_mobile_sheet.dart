import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api_constant/api_client.dart';
import '../../di/global_di.dart';
import '../../theme/app_theme.dart';
import '../whatsapp_app_invitation.dart';

typedef VerifiedRecipient = ({String userId, String mobile, String name});

Future<VerifiedRecipient?> verifyMobileForShare(BuildContext context) {
  return showModalBottomSheet<VerifiedRecipient>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.appColors.background,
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
  bool _notRegistered = false;
  VerifiedRecipient? _recipient;
  String? _error;

  Future<void> _shareAppOnWhatsApp() async {
    final number = _mobile.text.trim();

    // Your current screen accepts 10-digit Indian mobile numbers.
    if (!RegExp(r'^[1-9][0-9]{9}$').hasMatch(number)) {
      setState(() {
        _error = 'Enter a valid 10-digit mobile number.';
      });
      return;
    }

    final whatsappUrl = whatsappAppInvitationUri(number);

    try {
      final opened = await launchUrl(
        whatsappUrl,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        setState(() {
          _error = 'Unable to open WhatsApp. Please try again.';
        });
      }
    } catch (error) {
      debugPrint('Unable to open WhatsApp: $error');

      if (mounted) {
        setState(() {
          _error = 'Unable to open WhatsApp. Please try again.';
        });
      }
    }
  }

  @override
  void dispose() {
    _mobile.dispose();
    super.dispose();
  }

  // Automatically verify when 10 digits are entered
  void _onMobileChanged(String value) {
    setState(() {
      _recipient = null;
      _notRegistered = false;
      _error = null;
    });

    if (value.isEmpty) return;

    // Starting zero validation
    if (value.startsWith('0')) {
      setState(() {
        _error = 'Do not start mobile number with 0.';
      });
      return;
    }

    // Automatically trigger verification
    if (value.length == 10) {
      _verify();
    }
  }

  Future<void> _verify() async {
    if (_checking) return;

    final number = _mobile.text.trim();

    // Starting zero validation
    if (number.startsWith('0')) {
      setState(() {
        _error = 'Do not start mobile number with 0.';
      });
      return;
    }

    // Validate exactly 10 digits
    if (!RegExp(r'^[1-9][0-9]{9}$').hasMatch(number)) {
      setState(() {
        _error = 'Enter a valid 10-digit mobile number.';
      });
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _checking = true;
      _error = null;
      _recipient = null;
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

      if (data is! Map ||
          data['status'] is! bool ||
          (data['status'] == true && data['result'] is! List)) {
        throw const FormatException('Invalid verification response');
      }
      final result = data['status'] == true ? data['result'] : null;

      if (result is List) {
        for (final user in result.whereType<Map>()) {
          final mobile = user['fld_mobile_no']?.toString().replaceAll(
            RegExp(r'\D'),
            '',
          );

          if (mobile == number &&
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
        _notRegistered = true;
        _error = 'This number is not registered. You can share on WhatsApp.';
      }
    } catch (_) {
      if (!mounted) return;

      _error = 'Unable to verify this number. Please try again.';
    } finally {
      if (mounted) {
        setState(() {
          _checking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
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
            // Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Verify mobile number',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: colors.textPrimary),
                  tooltip: 'Close',
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Mobile number field
            TextField(
              controller: _mobile,
              readOnly: _checking,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              cursorColor: colors.primary,

              // Allow only 10 numeric digits
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],

              style: TextStyle(color: colors.textPrimary),

              // Automatically verify
              onChanged: _onMobileChanged,

              onSubmitted: (_) {
                if (!verified && !_checking) {
                  _verify();
                }
              },

              decoration: InputDecoration(
                labelText: 'Mobile number',
                hintText: 'Enter 10-digit mobile number',

                labelStyle: TextStyle(color: colors.textSecondary),

                hintStyle: TextStyle(color: colors.textSecondary),

                floatingLabelStyle: TextStyle(color: colors.primary),

                filled: true,
                fillColor: colors.surface,

                prefixIcon: Icon(
                  Icons.phone_outlined,
                  color: colors.textSecondary,
                ),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),

                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),

                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.primary, width: 1.5),
                ),

                // Inline validation message
                errorText: _error,
                errorMaxLines: 3,

                // No Verify button
                suffixIcon: _checking
                    ? Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.primary,
                          ),
                        ),
                      )
                    : verified
                    ? Icon(Icons.check_circle, color: colors.primary)
                    : null,
              ),
            ),

            // Verification loading text
            if (_checking) ...[
              const SizedBox(height: 10),
              Text(
                'Verifying mobile number...',
                style: TextStyle(color: colors.textSecondary, fontSize: 13),
              ),
            ],

            // Verified recipient details
            if (verified) ...[
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: colors.background,
                      child: Icon(Icons.person_outline, color: colors.primary),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _recipient!.name.isEmpty
                                ? 'Number verified'
                                : _recipient!.name,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            'Share the selected details with this account.',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Icon(Icons.verified_outlined, color: colors.primary),
                  ],
                ),
              ),
            ],

            if (_notRegistered && !_checking) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _shareAppOnWhatsApp,
                icon: const Icon(Icons.chat_outlined),
                label: const Text('Share on WhatsApp'),
              ),
            ],

            const SizedBox(height: 20),

            // Share button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.background,
                disabledBackgroundColor: colors.border,
                disabledForegroundColor: colors.textSecondary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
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
