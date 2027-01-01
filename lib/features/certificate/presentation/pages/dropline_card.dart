import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/features/profile/presentation/pages/my_card_page.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/certificate/data/certificat_datasource.dart';
import 'package:dropline/features/certificate/data/repositories.dart';
import 'package:dropline/features/certificate/domain/usecases/certificate_usecase.dart';
import 'package:dropline/features/certificate/domain/entity/shared_profile_entity.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_bloc.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_event.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DroplineCardItem {
  const DroplineCardItem({
    required this.name,
    required this.designation,
    this.company = '',
    this.phone = '',
    this.email = '',
    this.companyId = '',
    this.certificates = const [],
    this.nextOfKin = '',
    this.relationship = '',
    this.nextOfKinPhone = '',
    this.supportInfo = '',
    this.sharedProfile,
  });

  final String name;
  final String designation;
  final String company;
  final String phone;
  final String email;
  final String companyId;
  final List<DroplineCardCertificate> certificates;
  final String nextOfKin;
  final String relationship;
  final String nextOfKinPhone;
  final String supportInfo;
  final SharedProfileEntity? sharedProfile;
}

class DroplineCardCertificate {
  const DroplineCardCertificate({
    required this.name,
    this.expiry = 'No expiry',
  });

  final String name;
  final String expiry;
}

class DroplineCard extends StatelessWidget {
  const DroplineCard({
    super.key,
    this.receivedCards = const [],
    this.sentCards = const [],
  });

  final List<DroplineCardItem> receivedCards;
  final List<DroplineCardItem> sentCards;

  @override
  Widget build(BuildContext context) {
    return WorkspaceDirectExit(
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: context.appColors.background,
          appBar: const CustomAppBar(title: 'Dropline Cards'),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                TabBar(
                  labelColor: context.appColors.primary,
                  unselectedLabelColor: context.mutedColor(
                    AppColors.textSecondary,
                  ),
                  indicatorColor: context.appColors.primary,
                  dividerColor: context.appColors.border,
                  labelStyle: TextStyle(fontWeight: FontWeight.w500),
                  tabs: [
                    Tab(text: 'My Cards'),
                    Tab(text: 'Received'),
                    Tab(text: 'Send'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      const MyCardPage(embedded: true),
                      _SharedCardList(
                        type: 'Received',
                        cards: receivedCards,
                        emptyMessage: 'No received cards yet',
                      ),
                      _SharedCardList(
                        type: 'Send',
                        cards: sentCards,
                        emptyMessage: 'No sent cards yet',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SharedCardList extends StatefulWidget {
  const _SharedCardList({
    required this.type,
    required this.cards,
    required this.emptyMessage,
  });

  final String type;
  final List<DroplineCardItem> cards;
  final String emptyMessage;

  @override
  State<_SharedCardList> createState() => _SharedCardListState();
}

class _SharedCardListState extends State<_SharedCardList> {
  Areabloc? _bloc;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.cards.isEmpty) _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
      if (userId.isEmpty) {
        setState(() => _error = 'Sign in to load cards.');
        return;
      }
      final bloc = _bloc ??= Areabloc(
        areausecase: CertificateUsecase(
          certificateRepository: CertificateRepositoryImp(
            Certificatedatasource(sl<DioClient>()),
          ),
        ),
      );
      bloc.add(GetSentReceivedCardEvent(userId: userId, type: widget.type));
      setState(() {});
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load cards.');
    }
  }

  @override
  void dispose() {
    _bloc?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isNotEmpty) {
      return _CardList(cards: widget.cards, emptyMessage: widget.emptyMessage);
    }
    if (_error != null) return _errorView(_error!);
    final bloc = _bloc;
    if (bloc == null) return const Center(child: CircularProgressIndicator());
    return BlocBuilder<Areabloc, Certificatestate>(
      bloc: bloc,
      builder: (context, state) {
        if (state.status == CertificateStatus.initial ||
            state.status == CertificateStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == CertificateStatus.failure) {
          return _errorView(state.errorMessage ?? 'Unable to load cards.');
        }
        final cards = (state.sharedProfileResponseEntity?.result ?? [])
            .map(
              (profile) => DroplineCardItem(
                name: widget.type == 'Send'
                    ? profile.shareToEmpName
                    : profile.shareFromEmpName,
                designation: profile.jobTrade,
                phone: widget.type == 'Send'
                    ? profile.shareToMobileNo
                    : profile.shareFromMobileNo,
                email: profile.email,
                nextOfKin: profile.kinName,
                relationship: profile.kinRelationship,
                nextOfKinPhone: profile.kinPhoneNumber,
                supportInfo: profile.healthSupport,
                sharedProfile: profile,
              ),
            )
            .toList();
        return _CardList(cards: cards, emptyMessage: widget.emptyMessage);
      },
    );
  }

  Widget _errorView(String message) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: _load, child: const Text('Retry')),
      ],
    ),
  );
}

class _CardList extends StatelessWidget {
  const _CardList({required this.cards, required this.emptyMessage});

  final List<DroplineCardItem> cards;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.badge_outlined,
                size: 48,
                color: context.appColors.textSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.appColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: cards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final card = cards[index];
        return Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            color: context.appColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.appColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.appColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: context.appColors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            card.name.trim().isEmpty
                                ? 'Name unavailable'
                                : card.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.appColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _showDetails(context, card),
                          style: TextButton.styleFrom(
                            foregroundColor: context.appColors.primary,
                            backgroundColor: context.appColors.primary
                                .withOpacity(0.08),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('View details'),
                        ),
                      ],
                    ),
                    if (card.phone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.phone_outlined,
                            size: 14,
                            color: context.appColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              card.phone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.appColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDetails(BuildContext context, DroplineCardItem card) {
    final profile = card.sharedProfile;
    final details = <(String, String)>[];
    void add(String label, String value, [String flag = '']) {
      if (value.trim().isNotEmpty && (flag.isEmpty || flag == '1')) {
        details.add((label, value.trim()));
      }
    }

    if (profile != null) {
      add('Name', profile.name, profile.isNameShare);
      add('Job title / trade', profile.jobTrade, profile.isJobTradeShare);
      add('Contact number', profile.mobileNo, profile.isMobileNoShare);
      add('Email address', profile.email, profile.isEmailShare);
      add('Country', profile.countryName);
      add('User type', profile.userType);
      add('Language', profile.language);
      add(
        'Address',
        [
          profile.addressLine1,
          profile.addressLine2,
          profile.townCity,
          profile.stateCountryRegion,
          profile.postcodeZipcode,
          profile.addressCountryName,
        ].where((value) => value.trim().isNotEmpty).join(', '),
        profile.addressShare,
      );
      add('Next of kin', profile.kinName, profile.isNextKinShare);
      add('Relationship', profile.kinRelationship, profile.isNextKinShare);
      add('Next of kin phone', profile.kinPhoneNumber, profile.isNextKinShare);
      add(
        'Medical / support info',
        profile.healthSupport,
        profile.isMedicalInfoShare,
      );
      for (final certificate in profile.certificateDetails) {
        add('Certificate', certificate.certificateName);
        add('Certificate file', certificate.certificateFile);
      }
    } else {
      add('Job title / trade', card.designation);
      add('Company', card.company);
      add('Company ID', card.companyId);
      add('Email address', card.email);
      add('Next of kin', card.nextOfKin);
      add('Relationship', card.relationship);
      add('Next of kin phone', card.nextOfKinPhone);
      add('Medical / support info', card.supportInfo);
      for (final certificate in card.certificates) {
        add('Certificate', '${certificate.name} (${certificate.expiry})');
      }
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.appColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        title: Row(
          children: [
            Expanded(
              child: Text(
                'Card details',
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
              color: context.appColors.textSecondary,
            ),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: details.isEmpty
                ? Text(
                    'No shared details available.',
                    style: TextStyle(color: context.appColors.textSecondary),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, detail) in details.indexed) ...[
                        if (index > 0)
                          Divider(height: 1, color: context.appColors.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                detail.$1,
                                style: TextStyle(
                                  color: context.appColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                detail.$2,
                                style: TextStyle(
                                  color: context.appColors.textPrimary,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
