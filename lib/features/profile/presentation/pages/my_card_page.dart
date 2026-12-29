import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';
import 'package:dropline/core/utility/widgets/verify_mobile_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/repositories/profile_cache.dart';
import '../../domain/usecases/get_user_profile.dart';


class MyCardPage extends StatefulWidget {
  const MyCardPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<MyCardPage> createState() => _MyCardPageState();
}

class _MyCardPageState extends State<MyCardPage> {
  late Future<List<_CardSection>> _card;
  final _selected = <String>{};
  bool _sharing = false;
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _card = _load();
  }

  void _debugSelectedDetails(List<_CardSection> sections) {
    if (!kDebugMode) return;

    debugPrint('========== SELECTED CARD DETAILS ==========');

    debugPrint('Selected IDs: $_selected');
    debugPrint('Total selected: ${_selected.length}');

    for (final section in sections) {
      for (final row in section.fields) {
        if (_selected.contains(row.id)) {
          debugPrint('Section: ${section.title}');
          debugPrint('Field ID: ${row.id}');
          debugPrint('Title: ${row.title}');
          debugPrint('Subtitle: ${row.subtitle}');
          debugPrint('Certificate ID: ${row.certificate?.certificateId ?? ''}');
          debugPrint('-----------------------------------');
        }
      }
    }

    debugPrint('==========================================');
  }

  Future<List<_CardSection>> _load() async {
    final login = await sl<SecureStorage>().readLoginResponse();
    final user = login?.result.firstOrNull;
    _userId = user?.userId.trim() ?? '';
    final profile = await sl<GetUserProfile>()(_userId);
    var phone = profile.phone.isEmpty
        ? user?.mobileNo.trim() ?? ''
        : profile.phone;
    var healthSupport = profile.healthSupport ?? '';
    if (profile.phone.isEmpty || profile.healthSupport == null) {
      try {
        final saved = await sl<ProfileCache>().read(_userId);
        final savedPhone = saved?.update.details.contactNumber.trim() ?? '';
        if (profile.phone.isEmpty && savedPhone.isNotEmpty) phone = savedPhone;
        if (profile.healthSupport == null) {
          healthSupport = saved?.update.healthSupport.trim() ?? '';
        }
      } catch (_) {
        // The server card is still usable if the local cache is unavailable.
      }
    }

    final kin = [
      profile.kinName,
      profile.kinRelationship,
      profile.kinPhone,
    ].where((part) => part.isNotEmpty).join(', ');
    final sections = [
      _CardSection('Profile', [
        _CardField.profile('name', 'Full name', profile.name, isName: true),
        _CardField.profile('trade', 'Job title / trade', profile.jobTrade),
        _CardField.profile('phone', 'Contact number', phone),
        _CardField.profile('email', 'Email address', profile.email),
        if (profile.language.isNotEmpty)
          _CardField('language', 'Language: ${profile.language}'),
      ]),
      _CardSection('Certificates', [
        for (final (index, certificate) in profile.certificates.indexed)
          _CardField(
            'certificate-${certificate.certificateId}-$index',
            certificate.certificateName.isEmpty
                ? 'Certificate'
                : certificate.certificateName,
            subtitle: _expiry(certificate),
            certificate: certificate,
          ),
      ]),
      _CardSection('Private details', [
        _CardField(
          'kin',
          'Next of kin',
          subtitle: kin.isEmpty ? 'Not provided' : kin,
          available: kin.isNotEmpty,
        ),
        _CardField(
          'support',
          'Medical / support info',
          subtitle: healthSupport.isEmpty ? 'Not provided' : healthSupport,
          available: healthSupport.isNotEmpty,
        ),
        if (profile.address.isNotEmpty)
          _CardField('address', 'Address', subtitle: profile.address),
      ]),
    ];
    if (mounted) {
      const defaults = {'name', 'trade', 'phone', 'email'};
      _selected.addAll(
        sections.first.fields
            .where((field) => field.available && defaults.contains(field.id))
            .map((field) => field.id),
      );
    }
    return sections;
  }

  String _expiry(CertificateEntity certificate) {
    final date = certificate.expiryDate.trim();
    if (date.isEmpty) {
      return certificate.expiryFlag == '1'
          ? 'Expiry date unavailable'
          : 'No expiry';
    }
    final parsed = DateFormat('dd/MM/yyyy').tryParseStrict(date);
    return 'Expires ${parsed == null ? date : DateFormat('d MMM y').format(parsed)}';
  }

  static const _shareFlags = {
    'name': 'is_name_share',
    'trade': 'is_job_trade_share',
    'phone': 'is_mobile_no_share',
    'email': 'is_email_share',
    'address': 'is_address_share',
    'kin': 'is_next_kin_share',
    'support': 'is_medical_info_share',
  };

  Future<void> _share(List<_CardSection> sections) async {
    if (_selected.isEmpty || _sharing) return;

    // STEP 1: Print selected checkbox details
    _debugSelectedDetails(sections);

    final recipient = await verifyMobileForShare(context);

    if (!mounted || recipient == null || _sharing) return;

    if (recipient.userId.isEmpty) {
      final lines = <String>['My Dropline card'];
      const labels = {
        'name': 'Full name',
        'trade': 'Job title / trade',
        'phone': 'Contact number',
        'email': 'Email address',
      };
      for (final section in sections) {
        for (final field in section.fields) {
          if (!_selected.contains(field.id) || !field.available) continue;
          final label = labels[field.id];
          final value = label == null ? field.title : '$label: ${field.title}';
          lines.add(
            field.subtitle.isEmpty ? value : '$value: ${field.subtitle}',
          );
          final file = field.certificate?.certificateFile.trim() ?? '';
          final uri = Uri.tryParse(file);
          if (uri != null &&
              (uri.scheme == 'https' || uri.scheme == 'http') &&
              uri.host.isNotEmpty) {
            lines.add(file);
          }
        }
      }
      final uri = Uri.https('wa.me', '/91${recipient.mobile}', {
        'text': lines.join('\n'),
      });
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      } catch (_) {}
      if (mounted) _message('Unable to open WhatsApp.');
      return;
    }

    setState(() => _sharing = true);

    try {
      final signedInId = (await sl<SecureStorage>().getUserId()).trim();

      if (!mounted) return;

      if (signedInId.isEmpty || signedInId != _userId) {
        _message('Your sign-in changed. Reopen My card to share.');
        return;
      }

      // STEP 2: Get selected certificate IDs
      final certificateIds = <String>{
        for (final section in sections)
          for (final row in section.fields)
            if (_selected.contains(row.id) && row.certificate != null)
              row.certificate!.certificateId.trim(),
      };

      // STEP 3: Prepare API payload
      final payload = <String, dynamic>{
        'login_user_id': signedInId,
        'share_to_mobile_no': recipient.mobile,
        'share_to_user_id': recipient.userId,

        for (final flag in _shareFlags.entries)
          flag.value: _selected.contains(flag.key) ? '1' : '',

        'certificate_arr': jsonEncode([
          for (final id in certificateIds) {'certificate_id': id, 'flag': 1},
        ]),
      };

      // STEP 4: Debug complete API request
      if (kDebugMode) {
        debugPrint('========== SHARE PROFILE API ==========');

        debugPrint('API: ${ApiClient.submitShareProfile}');
        debugPrint('Recipient ID: ${recipient.userId}');
        debugPrint('Recipient Mobile: ${recipient.mobile}');
        debugPrint('Recipient Name: ${recipient.name}');
        debugPrint('Selected Certificates: $certificateIds');

        debugPrint(
          'Request Payload:\n'
          '${const JsonEncoder.withIndent('  ').convert(payload)}',
        );

        debugPrint('=======================================');
      }

      // STEP 5: Call API
      final response = await sl<Dio>().post(
        ApiClient.submitShareProfile,
        data: FormData.fromMap(payload),
      );

      // STEP 6: Debug API response
      if (kDebugMode) {
        debugPrint('========== SHARE PROFILE RESPONSE ==========');
        debugPrint('Status Code: ${response.statusCode}');
        debugPrint('Response: ${response.data}');
        debugPrint('============================================');
      }

      if (!mounted) return;

      final data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;

      final success = data is Map && data['status'] == true;

      final message = data is Map ? data['message']?.toString().trim() : null;

      if (!success) {
        _message(
          message != null && message.isNotEmpty
              ? message
              : 'Unable to share profile.',
        );
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('========== SHARE PROFILE API ERROR ==========');
        debugPrint('Error Type: ${e.type}');
        debugPrint('Error Message: ${e.message}');
        debugPrint('Status Code: ${e.response?.statusCode}');
        debugPrint('Error Response: ${e.response?.data}');
        debugPrint('=============================================');
      }

      if (mounted) {
        _message('Unable to share the selected details. Try again.');
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Share Profile Error: $e');
        debugPrint('StackTrace: $stackTrace');
      }

      if (mounted) {
        _message('Unable to share the selected details. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final foreground = context.appColors.textPrimary;
    final muted = context.appColors.textSecondary;
    return Scaffold(
      backgroundColor: context.appColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.embedded)
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).maybePop(),
                          style: IconButton.styleFrom(
                            backgroundColor: context.appColors.surface,
                            foregroundColor: muted,
                            minimumSize: const Size(44, 44),
                            side: BorderSide(color: context.appColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'My card',
                            style: TextStyle(
                              color: foreground,
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (!widget.embedded) const SizedBox(height: 12),
                  Text(
                    'Tick what you want to share',
                    style: TextStyle(color: muted, fontSize: 15),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: FutureBuilder<List<_CardSection>>(
                      future: _card,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          final error = snapshot.error;
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  error is StateError
                                      ? error.message.toString()
                                      : 'Unable to load your card.',
                                  style: TextStyle(color: foreground),
                                  textAlign: TextAlign.center,
                                ),
                                TextButton(
                                  onPressed: () => setState(() {
                                    _selected.clear();
                                    _card = _load();
                                  }),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          );
                        }
                        final sections = snapshot.data ?? const [];
                        if (sections.isEmpty) {
                          return Center(
                            child: Text(
                              'No profile details to share yet.',
                              style: TextStyle(color: muted),
                            ),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                child: _panel(sections, foreground, muted),
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _selected.isEmpty || _sharing
                                  ? null
                                  : () => _share(sections),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 52),
                                backgroundColor:
                                    context.appColors.buttonPrimary,
                                foregroundColor: context.appColors.buttonText,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              child: Text(
                                _sharing ? 'Sharing…' : 'Share Selected',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(List<_CardSection> sections, Color foreground, Color muted) {
    final border = context.appColors.border;
    return Material(
      color: context.appColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: border),
        borderRadius: BorderRadius.circular(19),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(17, 17, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, section) in sections.indexed) ...[
              if (index > 0) Divider(height: 22, color: border),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  section.title,
                  style: TextStyle(color: muted, fontWeight: FontWeight.w700),
                ),
              ),
              if (section.fields.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No certificates',
                    style: TextStyle(color: muted),
                  ),
                ),
              for (final row in section.fields) ...[
                CheckboxListTile(
                  value: _selected.contains(row.id),
                  onChanged:
                      _sharing ||
                          !row.available ||
                          (!_shareFlags.containsKey(row.id) &&
                              (row.certificate?.certificateId.trim().isEmpty ??
                                  true))
                      ? null
                      : (checked) => setState(() {
                          if (checked == true) {
                            _selected.add(row.id);
                          } else {
                            _selected.remove(row.id);
                          }
                        }),
                  activeColor: context.appColors.primary,
                  checkColor: context.appColors.primaryText,
                  checkboxShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  side: BorderSide(color: muted),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.trailing,
                  secondary: row.isName
                      ? CircleAvatar(
                          backgroundColor: context.appColors.inputBackground,
                          foregroundColor: foreground,
                          child: row.available
                              ? Text(
                                  row.title
                                      .split(RegExp(r'\s+'))
                                      .take(2)
                                      .map(
                                        (word) =>
                                            word.characters.first.toUpperCase(),
                                      )
                                      .join(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : const Icon(Icons.person_outline),
                        )
                      : null,
                  title: Text(
                    row.title,
                    style: TextStyle(
                      color: foreground,
                      fontSize: row.isName ? 20 : 16,
                      fontWeight: row.isName
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  subtitle: row.subtitle.isEmpty
                      ? null
                      : Text(row.subtitle, style: TextStyle(color: muted)),
                ),
                if (row.isName && section.fields.length > 1)
                  Divider(height: 10, color: border),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _CardSection {
  const _CardSection(this.title, this.fields);

  final String title;
  final List<_CardField> fields;
}

class _CardField {
  const _CardField(
    this.id,
    this.title, {
    this.subtitle = '',
    this.isName = false,
    this.certificate,
    this.available = true,
  });

  factory _CardField.profile(
    String id,
    String label,
    String value, {
    bool isName = false,
  }) {
    return _CardField(
      id,
      value.isEmpty ? label : value,
      subtitle: value.isEmpty ? 'Not provided' : '',
      isName: isName,
      available: value.isNotEmpty,
    );
  }

  final String id;
  final String title;
  final String subtitle;
  final bool isName;
  final CertificateEntity? certificate;
  final bool available;
}
