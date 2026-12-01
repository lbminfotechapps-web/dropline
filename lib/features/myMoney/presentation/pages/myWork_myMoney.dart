import 'package:dropline/core/router/app_router.dart';
import 'package:dropline/features/myMoney/presentation/pages/rate_shift_page.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/app_text_styles.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:go_router/go_router.dart';

class MyMoneyPage extends StatelessWidget {
  const MyMoneyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor(AppColors.background),
      appBar: const CustomAppBar(title: 'My money'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rate & Shift
              _buildMoneyCard(
                context: context,
                title: 'Rate & shift',
                icon: Icons.tune_rounded,
                onTap: () => context.push(AppRouter.rateShift),
              ),

              const SizedBox(height: 15),

              _buildMoneyCard(
                context: context,
                title: 'Earnings',
                icon: Icons.account_balance_wallet_outlined,
                onTap: () => context.push(AppRouter.earnings),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMoneyCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: context.surfaceColor(AppColors.cardBackground),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: context.borderColor(AppColors.border),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: context
            .accentColor(AppColors.primary)
            .withValues(alpha: 0.15),
        child: Container(
          width: double.infinity,
          height: 118,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Row(
            children: [
              // Card Icon
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: context.selectedColor(AppColors.surface),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: context.accentColor(AppColors.iconColor),
                  size: 25,
                ),
              ),

              const SizedBox(width: 18),

              // Card Title
              Expanded(
                child: Text(
                  title,
                  style: context.themedText(AppTextStyles.titleSmall),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
