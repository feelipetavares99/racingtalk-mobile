import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageRoute;
import 'package:dio/dio.dart' show DioException;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/shell/hosted_ui/root_scaffold.dart';
import 'package:fluxer_app/features/team/presentation/team_texts.dart';
import 'package:fluxer_app/features/team/providers/team_providers.dart';
import 'package:fluxer_app/features/ui/ui.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';
import 'package:fluxer_app/shared/utils/guild_user_display.dart';

Route<void> teamRoute(Widget page) {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return CupertinoPageRoute<void>(builder: (_) => page);
  }
  return MaterialPageRoute<void>(builder: (_) => page);
}

/// Digits that keep their width, so times line up.
const List<FontFeature> kTabularFigures = <FontFeature>[
  FontFeature.tabularFigures(),
];

class TeamPageFrame extends StatelessWidget {
  const TeamPageFrame({
    required this.title,
    required this.child,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return HostedUiRootScaffold(
      child: Scaffold(
        backgroundColor: context.colors.backgroundPrimary,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.layout.s3,
                  vertical: context.layout.s2,
                ),
                child: Row(
                  children: <Widget>[
                    FluxerButton.circle(
                      icon: PhosphorIconsBold.caretLeft,
                      variant: FluxerButtonVariant.secondary,
                      size: FluxerButtonSize.small,
                      iconSize: 20,
                      semanticLabel: TeamTexts.of(context).back,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    SizedBox(width: context.layout.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: context.textStyles.heading,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: context.textStyles.bodySmall.copyWith(
                                color: context.colors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tabs that shrink instead of running off a narrow screen.
class TeamTabs extends StatelessWidget {
  const TeamTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: context.layout.pageGutter),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: FluxerSegmentedTabs(
        tabs: <FluxerTab>[
          for (final String label in labels) FluxerTab(label: label),
        ],
        selectedIndex: selectedIndex,
        onChanged: onChanged,
      ),
    ),
  );
}

/// The scrolling body every team screen uses.
class TeamList extends StatelessWidget {
  const TeamList({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        context.layout.pageGutter,
        context.layout.s2,
        context.layout.pageGutter,
        context.layout.s6 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: children.length,
      separatorBuilder: (_, _) => SizedBox(height: context.layout.s3),
      itemBuilder: (_, int index) => children[index],
    );
  }
}

class TeamCard extends StatelessWidget {
  const TeamCard({required this.child, this.onTap, this.padding, super.key});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = context.layout.radiusXl;
    final Widget content = Padding(
      padding: padding ?? EdgeInsets.all(context.layout.s4),
      child: child,
    );
    return Material(
      color: context.colors.backgroundSecondary,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: context.colors.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}

class TeamSectionTitle extends StatelessWidget {
  const TeamSectionTitle(this.title, {this.hint, super.key});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: context.layout.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              title,
              style: context.textStyles.bodyMedium.copyWith(
                color: context.colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (hint != null) TeamHint(hint!),
        ],
      ),
    );
  }
}

/// A short message above the content, with a button when trying again helps.
class TeamNotice extends StatelessWidget {
  const TeamNotice(this.text, {this.onRetry, super.key});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => TeamCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TeamHint(text),
        if (onRetry != null) ...<Widget>[
          SizedBox(height: context.layout.s3),
          FluxerButton.secondary(
            label: TeamTexts.of(context).retry,
            onPressed: onRetry,
          ),
        ],
      ],
    ),
  );
}

class TeamHint extends StatelessWidget {
  const TeamHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.textStyles.bodySmall.copyWith(
      color: context.colors.textSecondary,
    ),
  );
}

/// A lap time, big enough to read at a glance.
class TeamTime extends StatelessWidget {
  const TeamTime(this.text, {this.large = false, this.color, super.key});

  final String text;
  final bool large;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    style: (large ? context.textStyles.heading : context.textStyles.bodyMedium)
        .copyWith(
          color: color ?? context.colors.textPrimary,
          fontWeight: FontWeight.w600,
          fontFeatures: kTabularFigures,
        ),
  );
}

class TeamMessage extends StatelessWidget {
  const TeamMessage({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.layout.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            PhosphorIcon(icon, size: 44, color: context.colors.brandPrimary),
            SizedBox(height: context.layout.s4),
            Text(
              title,
              style: context.textStyles.heading,
              textAlign: TextAlign.center,
            ),
            if (body != null) ...<Widget>[
              SizedBox(height: context.layout.s2),
              Text(
                body!,
                style: context.textStyles.bodyMedium.copyWith(
                  color: context.colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...<Widget>[
              SizedBox(height: context.layout.s5),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class TeamLoadFailed extends StatelessWidget {
  const TeamLoadFailed({required this.onRetry, this.error, super.key});

  final Object? error;

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final TeamTexts texts = TeamTexts.of(context);
    final Object? error = this.error;
    final int? status = error is DioException
        ? error.response?.statusCode
        : null;
    if (status == 403 || status == 404) {
      return TeamMessage(
        icon: PhosphorIconsBold.warningCircle,
        title: texts.unavailable,
        body: texts.unavailableBody,
      );
    }
    return TeamMessage(
      icon: PhosphorIconsBold.warningCircle,
      title: texts.loadFailed,
      action: FluxerButton.secondary(
        label: texts.retry,
        fitContent: true,
        onPressed: onRetry,
      ),
    );
  }
}

/// Shows loading, failure with a retry button, or the value.
class TeamAsync<T> extends StatelessWidget {
  const TeamAsync({
    required this.value,
    required this.onRetry,
    required this.builder,
    super.key,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T value) builder;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncValue<T>(hasValue: true, :final T value) => builder(value),
    AsyncValue<T>(isLoading: true) => const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: FluxerLoadingSpinner()),
    ),
    _ => TeamLoadFailed(onRetry: onRetry, error: value.error),
  };
}

class TeamDriverName extends ConsumerWidget {
  const TeamDriverName({
    required this.userId,
    required this.guildId,
    this.style,
    super.key,
  });

  final String userId;
  final String? guildId;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GuildUserDisplay? driver = ref.watch(
      teamDriverProvider((userId: userId, guildId: guildId)),
    );
    return Text(
      driver?.displayName ?? TeamTexts.unknown,
      style: style ?? context.textStyles.username,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class TeamDriverAvatar extends ConsumerWidget {
  const TeamDriverAvatar({
    required this.userId,
    required this.guildId,
    this.size = 44,
    super.key,
  });

  final String userId;
  final String? guildId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GuildUserDisplay? driver = ref.watch(
      teamDriverProvider((userId: userId, guildId: guildId)),
    );
    return ExcludeSemantics(
      child: FluxerAvatar.user(
        userId: userId,
        imageUrl: driver?.avatarUrl,
        fallbackText: driver?.displayName,
        avatarColor: driver?.avatarColor,
        showStatus: false,
        size: size,
      ),
    );
  }
}

String? trackAndCarLine(String? track, String? car) {
  final String line = <String?>[track, car].nonNulls.join(' · ');
  return line.isEmpty ? null : line;
}
