import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/comic/comic_related_model.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicDetailRelatedPage extends StatelessWidget {
  final ComicRelatedModel related;
  const ComicDetailRelatedPage(this.related, {super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        children: [
          ListTile(
            title: Text(
              "作品相关",
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            trailing: IconButton(
              onPressed: () {
                AppNavigator.closePage();
              },
              icon: const Icon(Icons.close),
            ),
            contentPadding: AppStyle.edgeInsetsL12,
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: AppStyle.edgeInsetsA12.copyWith(top: 0),
              children: [
                ...related.authorComics.map(
                  (e) => buildCard(context, "${e.authorName}的其他作品", e.data,
                      onTap: () {
                    AppNavigator.toComicAuthorDetail(e.authorId);
                  }),
                ),
                buildCard(context, "同类题材作品", related.themeComics),
                buildCard(context, "轻小说", related.novels, isComic: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCard(
    BuildContext context,
    String title,
    List<ComicRelatedItemModel> list, {
    Function()? onTap,
    bool isComic = true,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Visibility(
      visible: list.isNotEmpty,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppStyle.edgeInsetsV8,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Visibility(
                  visible: onTap != null,
                  child: IconButton(
                    onPressed: onTap,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ),
              ],
            ),
          ),
          LayoutBuilder(builder: (ctx, constraints) {
            var count = constraints.maxWidth ~/ 160;
            if (count < 3) count = 3;

            return MasonryGridView.count(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: list.length,
              crossAxisCount: count,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              itemBuilder: (_, i) {
                var item = list[i];
                final isOngoing = item.status == "连载中";
                return ShadowCard(
                  onTap: () {
                    if (isComic) {
                      AppNavigator.toComicDetail(item.id);
                    } else {
                      AppNavigator.toNovelDetail(item.id);
                    }
                  },
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          AspectRatio(
                            aspectRatio: 27 / 36,
                            child: NetImage(
                              item.cover,
                              borderRadius: 16,
                            ),
                          ),
                          Positioned(
                            right: 6,
                            top: 6,
                            child: Container(
                              decoration: BoxDecoration(
                                color: isOngoing
                                    ? colorScheme.primaryContainer
                                    : colorScheme.tertiaryContainer,
                                borderRadius: AppStyle.radiusFull,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              child: Text(
                                item.status,
                                style: textTheme.labelSmall?.copyWith(
                                  color: isOngoing
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onTertiaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      AppStyle.vGap4,
                      Padding(
                        padding: AppStyle.edgeInsetsA8,
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          })
        ],
      ),
    );
  }
}
