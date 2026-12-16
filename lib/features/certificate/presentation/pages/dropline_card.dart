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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: context.backgroundColor(AppColors.background),
        appBar: const CustomAppBar(title: 'Dropline Cards'),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: context.mutedColor(
                  AppColors.textSecondary,
                ),
                indicatorColor: AppColors.primary,
                dividerColor: context.borderColor(AppColors.border),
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
            .map((profile) => DroplineCardItem(
                  name: profile.name,
                  designation: profile.jobTrade,
                  phone: profile.mobileNo,
                  email: profile.email,
                  nextOfKin: profile.kinName,
                  relationship: profile.kinRelationship,
                  nextOfKinPhone: profile.kinPhoneNumber,
                  supportInfo: profile.healthSupport,
                ))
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
                color: context.mutedColor(AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.mutedColor(AppColors.textSecondary),
                ),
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
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.surfaceColor(AppColors.surface),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.borderColor(AppColors.border)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: context.backgroundColor(AppColors.background),
                child: Icon(
                  Icons.person_outline,
                  color: context.accentColor(AppColors.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.name,
                      style: TextStyle(
                        color: context.foregroundColor(AppColors.textPrimary),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (card.designation.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        card.designation,
                        style: TextStyle(
                          color: context.mutedColor(AppColors.textSecondary),
                        ),
                      ),
                    ],
                    if (card.company.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        card.company,
                        style: TextStyle(
                          color: context.mutedColor(AppColors.textSecondary),
                        ),
                      ),
                    ],
                    if (card.phone.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(card.phone, style: TextStyle(
                        color: context.mutedColor(AppColors.textSecondary),
                      )),
                    ],
                    if (card.email.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(card.email, style: TextStyle(
                        color: context.mutedColor(AppColors.textSecondary),
                      )),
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
}
