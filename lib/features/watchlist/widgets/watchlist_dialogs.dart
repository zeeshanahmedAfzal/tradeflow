import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/constants/app_colors.dart';

import '../controllers/watchlist_controller.dart';
import '../models/watchlist_config.dart';

Future<void> editWatchlistName(
  WatchlistController controller, {
  Watchlist? list,
}) async {
  final name = await Get.dialog<String>(_NameDialog(
    currentName: list?.name,
    validate: (value) => controller.nameError(value, exceptId: list?.id),
  ));
  if (name == null || controller.isClosed) return;
  if (list == null) {
    controller.create(name);
  } else {
    controller.rename(list.id, name);
  }
}

enum _ManageAction { rename, delete }


Future<void> manageWatchlists(WatchlistController controller) async {
  final lists = controller.lists;

  final result =
  await Get.dialog<({ _ManageAction action, Watchlist list })>(
    _ManageWatchlistsDialog(lists: lists),
  );

  if (result == null || controller.isClosed) return;

  if (result.action == _ManageAction.rename) {
    await editWatchlistName(controller, list: result.list);
    return;
  }

  final confirmed = await Get.dialog<bool>(
    _DeleteWatchlistDialog(name: result.list.name),
  );

  if (confirmed == true && !controller.isClosed) {
    controller.delete(result.list.id);
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.currentName,
    required this.validate,
  });

  final String? currentName;
  final String? Function(String) validate;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _form = GlobalKey<FormState>();
  late String _name = widget.currentName ?? '';

  void _submit() {
    if (_form.currentState?.validate() ?? false) {
      Get.back(result: _name.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = widget.currentName == null;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const actionPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 10);
    const actionShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    );

    return Dialog(
      backgroundColor: colors.surface,
      elevation: 8,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 460,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dialog title
                Text(
                  creating ? 'Create watchlist' : 'Rename watchlist',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Text(
                  creating
                      ? 'Give your watchlist a name to organize your favorite stocks.'
                      : 'Enter a new name for your watchlist.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 10),

                // Input label
                // Text(
                //   'WATCHLIST NAME',
                //   style: theme.textTheme.labelMedium?.copyWith(
                //     fontWeight: FontWeight.w700,
                //     letterSpacing: 1,
                //     color: colors.primary,
                //   ),
                // ),

                const SizedBox(height: 16),

                TextFormField(
                  autofocus: true,
                  initialValue: widget.currentName,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  maxLength: 30,
                  onChanged: (value) => _name = value,
                  onFieldSubmitted: (_) => _submit(),
                  validator: (value) => widget.validate(value ?? ''),
                  decoration: InputDecoration(
                    labelText: 'Enter WatchList Name',
                    labelStyle: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      letterSpacing: 1,
                      color: colors.primary,
                    ),
                    counterText: '',
                    filled: true,
                    fillColor: colors.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: colors.outlineVariant,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: colors.outlineVariant,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: colors.primary,
                        width: 2,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: colors.error,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back<void>(),
                        style: OutlinedButton.styleFrom(
                          padding: actionPadding,
                          shape: actionShape,
                          side: BorderSide(color: colors.outline),
                        ),
                        child: const Text(
                          'Cancel',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          padding: actionPadding,
                          shape: actionShape,
                        ),
                        child: Text(
                          creating ? 'Create' : 'Save',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}



class _ManageWatchlistsDialog extends StatelessWidget {
  const _ManageWatchlistsDialog({required this.lists});

  final List<Watchlist> lists;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const actionPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 0);
    const actionShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    );
    return Dialog(
      backgroundColor: colors.surface,
      elevation: 8,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 480,
          maxHeight: 560,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Manage Watchlists',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 22,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Get.back<void>(),
                        icon: const Icon(Icons.close),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rename or delete your saved watchlists.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Text(
                '${lists.length} WATCHLIST${lists.length == 1 ? '' : 'S'}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  fontSize: 12
                ),
              ),

              const SizedBox(height: 12),

              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: lists.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final list = lists[index];

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: colors.outlineVariant,
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            height: 30,
                            // decoration: BoxDecoration(
                            //   color: colors.primaryContainer,
                            //   borderRadius: BorderRadius.circular(0),
                            // ),
                            child: Icon(
                              Icons.bookmark_outline,
                              color: AppColors.brand,
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              list.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),

                          IconButton(
                            tooltip: 'Rename ${list.name}',
                            onPressed: () => Get.back(
                              result: (
                              action: _ManageAction.rename,
                              list: list,
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined),
                          ),

                          IconButton(
                            tooltip: lists.length == 1
                                ? 'Keep at least one watchlist'
                                : 'Delete ${list.name}',
                            onPressed: lists.length == 1
                                ? null
                                : () => Get.back(
                              result: (
                              action: _ManageAction.delete,
                              list: list,
                              ),
                            ),
                            color: colors.error,
                            icon: const Icon(Icons.delete_outline,color: Colors.red,),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Get.back<void>(),
                  style: FilledButton.styleFrom(
                    padding: actionPadding,
                    shape: actionShape,
                  ),
                  child: const Text(
                    'Done',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}



class _DeleteWatchlistDialog extends StatelessWidget {
  const _DeleteWatchlistDialog({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Dialog(
      backgroundColor: colors.surface,
      elevation: 8,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.delete_outline,
                  color: colors.onErrorContainer,
                  size: 26,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'Delete watchlist?',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Are you sure you want to remove "$name" and its saved stocks? This action cannot be undone.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 28),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text('Cancel'),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.error,
                        foregroundColor: colors.onError,
                      ),
                      onPressed: () => Get.back(result: true),
                      child: const Text('Delete'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
