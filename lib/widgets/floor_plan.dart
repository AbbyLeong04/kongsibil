import 'package:flutter/material.dart';

import '../models/space.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// 每种空间的颜色：已出租房间 = 绿；空房 = 白；共用空间 = 橙
class SpaceColors {
  const SpaceColors(this.fill, this.border, this.accent);

  final Color fill;
  final Color border;
  final Color accent; // 价格文字和选中时的边框

  static const rented = SpaceColors(Color(0xFFE6F4F1), Color(0xFF9FD3C8), AppColors.primary);
  static const vacant = SpaceColors(Colors.white, AppColors.outline, AppColors.inkMuted);
  static const shared = SpaceColors(Color(0xFFFFF7ED), Color(0xFFF6C9A5), AppColors.secondary);

  static SpaceColors of(Space s) {
    if (!s.isRoom) return shared;
    return s.isVacant ? vacant : rented;
  }
}

class FloorPlan extends StatelessWidget {
  const FloorPlan({
    super.key,
    required this.spaces,
    this.selectedId,
    this.onSpaceTap,
  });

  final List<Space> spaces;
  final int? selectedId;
  final ValueChanged<Space>? onSpaceTap;

  static const gridSize = 10.0;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1 / 1.1, // 比正方形稍微高一点，和设计一样
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.ink, width: 2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            // 一格是多少像素：依照实际可用的宽高计算，所以任何手机尺寸都适用
            final unitW = box.maxWidth / gridSize;
            final unitH = box.maxHeight / gridSize;

            return Stack(
              children: [
                for (final space in spaces)
                  Positioned(
                    left: space.x * unitW,
                    top: space.y * unitH,
                    width: space.w * unitW,
                    height: space.h * unitH,
                    child: _SpaceBlock(
                      space: space,
                      selected: space.id == selectedId,
                      onTap: onSpaceTap == null ? null : () => onSpaceTap!(space),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SpaceBlock extends StatelessWidget {
  const _SpaceBlock({required this.space, required this.selected, this.onTap});

  final Space space;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceColors.of(space);
    final price = space.price == null ? null : rmShort(space.price!);
    final who = space.isRoom ? (space.tenantName ?? 'Available') : null;

    const nameStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink);
    final priceStyle = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: colors.accent);
    const whoStyle = TextStyle(fontSize: 11, color: AppColors.inkMuted);

    return Padding(
      padding: const EdgeInsets.all(1.5), // 方块之间留一点缝
      child: Semantics(
        button: onTap != null,
        selected: selected,
        label: [space.name, if (price != null) price, if (who != null) who].join(', '),
        child: Material(
          color: colors.fill,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: selected ? colors.accent : colors.border,
              width: selected ? 3 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: LayoutBuilder(
                builder: (context, box) {
                  // 按方块高度决定显示多少行，太矮的方块挤成一行
                  if (box.maxHeight < 40) {
                    return Text(
                      [space.name, if (price != null) price].join(' · '),
                      style: nameStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(space.name, style: nameStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (price != null) Text(price, style: priceStyle),
                      if (who != null && box.maxHeight >= 58)
                        Text(who, style: whoStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}