import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_bloc.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_event.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_state.dart';

/// The heart for one place. Tap to add it to the user's favorites, tap again
/// to remove it. It fills (gold) at once and the backend is updated behind
/// it; if that fails the heart goes back and a message is shown.
///
/// Only for signed-in users: show the login button to guests instead.
class FavoriteButton extends StatelessWidget {
  final Place place;
  final double size;

  /// Colour of the empty heart.
  final Color? color;

  const FavoriteButton({
    super.key,
    required this.place,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FavoritesBloc, FavoritesState>(
      listenWhen: (prev, curr) =>
          curr.toggleErrorCount != prev.toggleErrorCount &&
          curr.toggleError != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(context.s.message(state.toggleError))),
          );
      },
      buildWhen: (prev, curr) =>
          prev.isFavorite(place) != curr.isFavorite(place),
      builder: (context, state) {
        final isFavorite = state.isFavorite(place);

        return IconButton(
          tooltip: isFavorite
              ? context.s.removeFromFavorites
              : context.s.addToFavorites,
          onPressed: () =>
              context.read<FavoritesBloc>().add(FavoriteToggled(place)),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            reverseDuration: Duration.zero,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: Tween<double>(begin: 0.6, end: 1).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
              ),
              child: child,
            ),
            child: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border_outlined,
              key: ValueKey(isFavorite),
              size: size,
              color: isFavorite ? context.appColors.accent : color,
            ),
          ),
        );
      },
    );
  }
}
