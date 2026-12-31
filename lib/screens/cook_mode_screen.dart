import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../theme/hearth_theme.dart';

class CookModeScreen extends StatefulWidget {
  const CookModeScreen({
    super.key,
    required this.recipe,
    required this.servings,
  });

  final Recipe recipe;
  final int servings;

  @override
  State<CookModeScreen> createState() => _CookModeScreenState();
}

class _CookModeScreenState extends State<CookModeScreen> {
  late final PageController _pageController;
  int _currentStep = 0;
  final Set<String> _checkedIngredients = {};

  // Active kitchen timer state
  Timer? _ticker;
  int _timerSecondsRemaining = 0;
  int _timerTotalSeconds = 0;
  bool _timerRunning = false;
  int? _timerOwnerStep;

  double get _scale => widget.servings / widget.recipe.baseServings;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startOrPauseTimer(int stepIndex, int minutes) {
    if (_timerOwnerStep == stepIndex && _timerRunning) {
      _ticker?.cancel();
      setState(() => _timerRunning = false);
      return;
    }

    if (_timerOwnerStep != stepIndex || _timerSecondsRemaining <= 0) {
      _timerTotalSeconds = minutes * 60;
      _timerSecondsRemaining = _timerTotalSeconds;
      _timerOwnerStep = stepIndex;
    }

    _ticker?.cancel();
    setState(() => _timerRunning = true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_timerSecondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _timerSecondsRemaining = 0;
          _timerRunning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Timer finished for step ${stepIndex + 1}!'),
            duration: const Duration(seconds: 5),
          ),
        );
      } else {
        setState(() => _timerSecondsRemaining--);
      }
    });
  }

  void _resetTimer(int minutes) {
    _ticker?.cancel();
    setState(() {
      _timerRunning = false;
      _timerTotalSeconds = minutes * 60;
      _timerSecondsRemaining = _timerTotalSeconds;
    });
  }

  void _addMinute() {
    setState(() {
      _timerSecondsRemaining += 60;
      if (_timerSecondsRemaining > _timerTotalSeconds) {
        _timerTotalSeconds = _timerSecondsRemaining;
      }
    });
  }

  String _formatClock(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    final mm = mins.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$mm:$ss';
    return '$mm:$ss';
  }

  void _showIngredientsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.62,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: HearthColors.divider,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Ingredients (${widget.servings} servings)',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: widget.recipe.ingredients.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final ing = widget.recipe.ingredients[i];
                            final checked = _checkedIngredients.contains(ing.id);
                            return CheckboxListTile(
                              value: checked,
                              contentPadding: EdgeInsets.zero,
                              activeColor: HearthColors.sage,
                              title: Text(
                                ing.formatted(scale: _scale),
                                style: TextStyle(
                                  fontSize: 15,
                                  color: checked ? HearthColors.taupe : HearthColors.espresso,
                                  decoration: checked ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _checkedIngredients.add(ing.id);
                                  } else {
                                    _checkedIngredients.remove(ing.id);
                                  }
                                });
                                setModalState(() {});
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _goToStep(int index) {
    if (index < 0 || index >= widget.recipe.steps.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.recipe.steps;
    final total = steps.length;
    final progress = total == 0 ? 1.0 : (_currentStep + 1) / total;
    final isDuoUnfolded = MediaQuery.sizeOf(context).width >= 660;
    final scheme = Theme.of(context).colorScheme;

    final stepPager = total == 0
        ? Center(
            child: Text(
              'Add directions to start Cook Mode.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          )
        : PageView.builder(
            controller: _pageController,
            itemCount: total,
            onPageChanged: (idx) => setState(() => _currentStep = idx),
            itemBuilder: (context, idx) {
              final step = steps[idx];
              final isThisTimer = _timerOwnerStep == idx;
              final displayedSeconds = isThisTimer && _timerTotalSeconds > 0
                  ? _timerSecondsRemaining
                  : (step.timerMinutes ?? 0) * 60;
              final timerActive = isThisTimer && _timerRunning;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: HearthColors.cardCream,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: HearthColors.divider),
                        boxShadow: HearthTheme.softShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'STEP ${idx + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          if (step.title.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              step.title,
                              style: HearthTheme.serifDisplay(
                                fontSize: 28,
                                color: HearthColors.espresso,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Text(
                            step.instruction,
                            style: const TextStyle(
                              fontSize: 19,
                              height: 1.62,
                              color: HearthColors.espresso,
                            ),
                          ),
                                    if (step.tip.isNotEmpty) ...[
                                      const SizedBox(height: 22),
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: HearthColors.sageTint,
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Icon(
                                              Icons.spa_outlined,
                                              color: HearthColors.sage,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    'Kitchen Tip',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w700,
                                                      color: HearthColors.sage,
                                                      letterSpacing: 0.4,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    step.tip,
                                                    style: HearthTheme.storyStyle(
                                                      fontSize: 14.5,
                                                      color: const Color(0xFF334232),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    if (step.timerMinutes != null &&
                                        step.timerMinutes! > 0) ...[
                                      const SizedBox(height: 26),
                                      Container(
                                        padding: const EdgeInsets.all(18),
                                        decoration: BoxDecoration(
                                          color: HearthColors.parchment,
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: timerActive
                                                ? HearthColors.terracotta
                                                : HearthColors.divider,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                const Icon(
                                                  Icons.timer_rounded,
                                                  size: 20,
                                                  color: HearthColors.terracotta,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _formatClock(displayedSeconds),
                                                  style: HearthTheme.serifDisplay(
                                                    fontSize: 36,
                                                    color: HearthColors.espresso,
                                                    letterSpacing: 1.0,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 14),
                                            Wrap(
                                              spacing: 10,
                                              runSpacing: 8,
                                              alignment: WrapAlignment.center,
                                              children: [
                                                FilledButton.icon(
                                                  onPressed: () => _startOrPauseTimer(
                                                      idx, step.timerMinutes!),
                                                  icon: Icon(timerActive
                                                      ? Icons.pause_rounded
                                                      : Icons.play_arrow_rounded),
                                                  label: Text(
                                                    timerActive
                                                        ? 'Pause Timer'
                                                        : isThisTimer &&
                                                                _timerSecondsRemaining > 0 &&
                                                                _timerSecondsRemaining <
                                                                    _timerTotalSeconds
                                                            ? 'Resume'
                                                            : 'Start ${step.timerMinutes} min',
                                                  ),
                                                ),
                                                if (isThisTimer) ...[
                                                  OutlinedButton(
                                                    onPressed: _addMinute,
                                                    child: const Text('+1 min'),
                                                  ),
                                                  OutlinedButton(
                                                    onPressed: () =>
                                                        _resetTimer(step.timerMinutes!),
                                                    child: const Text('Reset'),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );

    final ingredientsPane = Container(
      width: 268,
      decoration: const BoxDecoration(
        color: HearthColors.cardCream,
        border: Border(right: BorderSide(color: HearthColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INGREDIENTS',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.primary,
                        letterSpacing: 1.4,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.servings} servings',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              itemCount: widget.recipe.ingredients.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final ing = widget.recipe.ingredients[i];
                final checked = _checkedIngredients.contains(ing.id);
                return CheckboxListTile(
                  value: checked,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: scheme.secondary,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    ing.formatted(scale: _scale),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: checked ? HearthColors.taupe : HearthColors.espresso,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _checkedIngredients.add(ing.id);
                      } else {
                        _checkedIngredients.remove(ing.id);
                      }
                    });
                  },
                );
              },
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: HearthColors.linen,
      appBar: AppBar(
        backgroundColor: HearthColors.linen,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Exit Cook Mode',
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'COOK MODE',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    letterSpacing: 1.5,
                  ),
            ),
            Text(
              widget.recipe.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        actions: [
          if (!isDuoUnfolded)
            TextButton.icon(
              onPressed: _showIngredientsSheet,
              icon: const Icon(Icons.checklist_rounded, size: 19),
              label: const Text('Ingredients'),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        total == 0 ? 'No steps yet' : 'Step ${_currentStep + 1} of $total',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: HearthColors.walnut,
                            ),
                      ),
                      if (_timerOwnerStep != null && _timerSecondsRemaining > 0)
                        InkWell(
                          onTap: () => _goToStep(_timerOwnerStep!),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _timerRunning
                                  ? scheme.primaryContainer
                                  : HearthColors.parchment,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 14,
                                  color: scheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Step ${_timerOwnerStep! + 1}: ${_formatClock(_timerSecondsRemaining)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: HearthColors.warmSand,
                      valueColor: AlwaysStoppedAnimation(scheme.primary),
                    ),
                  ),
                ],
              ),
            ),

            // Body: side-by-side book mode on iPhone Duo unfolded / iPad,
            // compact swipe deck on regular phone & Duo outer screen.
            Expanded(
              child: isDuoUnfolded
                  ? Row(
                      children: [
                        ingredientsPane,
                        Expanded(child: stepPager),
                      ],
                    )
                  : stepPager,
            ),

            // Bottom navigation bar
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: HearthColors.cardCream,
                border: Border(top: BorderSide(color: HearthColors.divider)),
              ),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _currentStep > 0 ? () => _goToStep(_currentStep - 1) : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Previous'),
                  ),
                  const Spacer(),
                  if (_currentStep < total - 1)
                    FilledButton.icon(
                      onPressed: () => _goToStep(_currentStep + 1),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Next Step'),
                    )
                  else
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: scheme.secondary),
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Bon appétit! Dish complete.')),
                        );
                      },
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Finish Cooking'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
