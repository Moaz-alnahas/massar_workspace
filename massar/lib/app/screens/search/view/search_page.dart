import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/screens/search/bloc/search_bloc.dart';
import 'package:massar/app/screens/search/bloc/search_event.dart';
import 'package:massar/app/screens/search/bloc/search_state.dart';
import 'package:massar/app/screens/search/widget/search_widget.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SearchBloc>(
      create: (context) => locator<SearchBloc>()..add(SearchStartedEvent()),
      child: const SearchPageView(),
    );
  }
}

class SearchPageView extends StatefulWidget {
  const SearchPageView({super.key});

  @override
  State<SearchPageView> createState() => _SearchPageViewState();
}

class _SearchPageViewState extends State<SearchPageView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocListener<SearchBloc, SearchState>(
          // "Load more" failed: keep the results on screen, just tell the user.
          listenWhen: (previous, current) =>
              current.errorMessage != null &&
              previous.errorMessage != current.errorMessage &&
              current.status == NetworkStatus.success,
          listener: (context, state) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.s.couldNotLoadMore)),
            );
          },
          child: Column(
            children: [
              SizedBox(height: AppSpacing.sm),
              SearchBox(controller: _searchController),
              SearchFilterBar(controller: _searchController),
              Expanded(
                child: BlocBuilder<SearchBloc, SearchState>(
                  builder: (context, state) {
                    if (state.status == NetworkStatus.inProgress) {
                      return const SearchResultsSkeleton();
                    } else if (state.status == NetworkStatus.failure) {
                      return ErrorScreen(
                        onRetry: () {
                          context
                              .read<SearchBloc>()
                              .add(SearchSubmittedEvent(state.filters));
                        },
                      );
                    } else {
                      return const SearchResults();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
