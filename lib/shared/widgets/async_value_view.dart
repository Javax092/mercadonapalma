import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'empty_state.dart';

class AsyncValueView<T> extends StatefulWidget {
  const AsyncValueView({
    required this.value,
    required this.data,
    this.onRetry,
    this.loadingLabel = 'Carregando dados...',
    this.errorTitle = 'Não foi possível carregar',
    this.errorMessage =
        'Verifique sua conexão e tente novamente em alguns instantes.',
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Future<void> Function()? onRetry;
  final String loadingLabel;
  final String errorTitle;
  final String errorMessage;

  @override
  State<AsyncValueView<T>> createState() => _AsyncValueViewState<T>();
}

class _AsyncValueViewState<T> extends State<AsyncValueView<T>> {
  bool _retrying = false;

  Future<void> _retry() async {
    if (_retrying || widget.onRetry == null) return;
    setState(() => _retrying = true);
    try {
      await widget.onRetry!();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.value.when(
      data: widget.data,
      loading: () => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox.square(
                dimension: 32,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(height: 14),
              Text(
                widget.loadingLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
      error: (_, __) => EmptyState(
        icon: Icons.cloud_off_outlined,
        title: widget.errorTitle,
        message: widget.errorMessage,
        actionLabel: widget.onRetry == null
            ? null
            : _retrying
                ? 'Tentando novamente...'
                : 'Tentar novamente',
        actionIcon: Icons.refresh_rounded,
        actionEnabled: !_retrying,
        onAction: widget.onRetry == null ? null : _retry,
      ),
    );
  }
}
