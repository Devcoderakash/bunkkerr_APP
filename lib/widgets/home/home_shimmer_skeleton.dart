import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../design/design_system.dart';
import '../responsive_center.dart';

/// Skeleton loading placeholder matching the Candy Bento Home rhythm.
class HomeShimmerSkeleton extends StatelessWidget {
  const HomeShimmerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        20,
        16,
        20,
        AppTheme.bottomNavClearance,
      ),
      child: ResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SkeletonBox(
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(
                        width: 90,
                        height: 12,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(height: 6),
                      SkeletonBox(
                        width: 150,
                        height: 22,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SkeletonBox(
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(24),
                ),
                const SizedBox(width: 8),
                SkeletonBox(
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(24),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // WeekStrip placeholder row.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 7; i++)
                  SkeletonBox(
                    width: 42,
                    height: 64,
                    borderRadius: BorderRadius.circular(20),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            // Hero Bento card placeholder.
            SkeletonBox(height: 210, borderRadius: BorderRadius.circular(30)),
            const SizedBox(height: 16),
            // 2-col Bento row placeholder.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SkeletonBox(
                    height: 196,
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      SkeletonBox(
                        height: 104,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      const SizedBox(height: 12),
                      SkeletonBox(
                        height: 80,
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SkeletonBox(height: 92, borderRadius: BorderRadius.circular(26)),
            const SizedBox(height: 20),
            SkeletonBox(height: 132, borderRadius: BorderRadius.circular(26)),
          ],
        ),
      ),
    );
  }
}
