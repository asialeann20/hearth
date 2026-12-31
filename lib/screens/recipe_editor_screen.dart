import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../services/photo_service.dart';
import '../theme/hearth_theme.dart';
import '../widgets/shared_widgets.dart';

class _IngredientDraft {
  _IngredientDraft({
    required this.id,
    String qty = '',
    String unit = '',
    String name = '',
    this.aisle = 'Pantry',
  })  : qtyCtrl = TextEditingController(text: qty),
        unitCtrl = TextEditingController(text: unit),
        nameCtrl = TextEditingController(text: name);

  final String id;
  final TextEditingController qtyCtrl;
  final TextEditingController unitCtrl;
  final TextEditingController nameCtrl;
  String aisle;

  void dispose() {
    qtyCtrl.dispose();
    unitCtrl.dispose();
    nameCtrl.dispose();
  }
}

class _StepDraft {
  _StepDraft({
    required this.id,
    String title = '',
    String instruction = '',
    String timer = '',
    String tip = '',
  })  : titleCtrl = TextEditingController(text: title),
        instructionCtrl = TextEditingController(text: instruction),
        timerCtrl = TextEditingController(text: timer),
        tipCtrl = TextEditingController(text: tip);

  final String id;
  final TextEditingController titleCtrl;
  final TextEditingController instructionCtrl;
  final TextEditingController timerCtrl;
  final TextEditingController tipCtrl;

  void dispose() {
    titleCtrl.dispose();
    instructionCtrl.dispose();
    timerCtrl.dispose();
    tipCtrl.dispose();
  }
}

class RecipeEditorScreen extends StatefulWidget {
  const RecipeEditorScreen({
    super.key,
    this.existing,
    this.cookbooks = const [],
    this.initialCookbookId,
    this.useCloud = false,
  });

  final Recipe? existing;
  final List<Cookbook> cookbooks;
  final String? initialCookbookId;
  final bool useCloud;

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _photoService = PhotoService();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _subtitleCtrl;
  late final TextEditingController _contributorCtrl;
  late final TextEditingController _relationshipCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _prepCtrl;
  late final TextEditingController _cookCtrl;
  late final TextEditingController _servingsCtrl;
  late final TextEditingController _storyCtrl;
  late final TextEditingController _sourceUrlCtrl;

  String _cookbookId = kDefaultCookbookId;
  String _category = 'Mains';
  String _selectedPhoto = '';
  bool _uploadingPhoto = false;
  final Set<String> _occasions = {};
  final Set<String> _dietary = {};
  final List<_IngredientDraft> _ingredients = [];
  final List<_StepDraft> _steps = [];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _subtitleCtrl = TextEditingController(text: e?.subtitle ?? '');
    _contributorCtrl = TextEditingController(text: e?.contributor ?? '');
    _relationshipCtrl = TextEditingController(text: e?.relationship ?? '');
    _yearCtrl = TextEditingController(text: e?.originYear?.toString() ?? '');
    _prepCtrl = TextEditingController(text: (e?.prepMinutes ?? 20).toString());
    _cookCtrl = TextEditingController(text: (e?.cookMinutes ?? 30).toString());
    _servingsCtrl = TextEditingController(text: (e?.baseServings ?? 4).toString());
    _storyCtrl = TextEditingController(text: e?.story ?? '');
    _sourceUrlCtrl = TextEditingController(text: e?.sourceUrl ?? '');
    _cookbookId = e?.cookbookId ??
        widget.initialCookbookId ??
        (widget.cookbooks.isNotEmpty ? widget.cookbooks.first.id : kDefaultCookbookId);
    _category = e?.category ?? 'Mains';
    _selectedPhoto = e?.imageAsset ?? 'assets/images/sunday_gravy.jpg';
    if (e != null) {
      _occasions.addAll(e.occasionTags);
      _dietary.addAll(e.dietaryTags);
      for (final ing in e.ingredients) {
        _ingredients.add(_IngredientDraft(
          id: ing.id,
          qty: ing.quantity != null ? ing.quantity.toString().replaceAll(RegExp(r'\.0$'), '') : '',
          unit: ing.unit,
          name: ing.name,
          aisle: ing.aisle,
        ));
      }
      for (final step in e.steps) {
        _steps.add(_StepDraft(
          id: step.id,
          title: step.title,
          instruction: step.instruction,
          timer: step.timerMinutes?.toString() ?? '',
          tip: step.tip,
        ));
      }
    }
    if (_ingredients.isEmpty) {
      _ingredients.add(_IngredientDraft(id: 'ing-init-1'));
      _ingredients.add(_IngredientDraft(id: 'ing-init-2'));
    }
    if (_steps.isEmpty) {
      _steps.add(_StepDraft(id: 'step-init-1'));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _contributorCtrl.dispose();
    _relationshipCtrl.dispose();
    _yearCtrl.dispose();
    _prepCtrl.dispose();
    _cookCtrl.dispose();
    _servingsCtrl.dispose();
    _storyCtrl.dispose();
    _sourceUrlCtrl.dispose();
    for (final i in _ingredients) {
      i.dispose();
    }
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ingredients = <Ingredient>[];
    for (var idx = 0; idx < _ingredients.length; idx++) {
      final d = _ingredients[idx];
      final name = d.nameCtrl.text.trim();
      if (name.isEmpty) continue;
      final qty = double.tryParse(d.qtyCtrl.text.trim());
      ingredients.add(
        Ingredient(
          id: d.id,
          name: name,
          quantity: qty,
          unit: d.unitCtrl.text.trim(),
          aisle: d.aisle,
        ),
      );
    }

    final steps = <RecipeStep>[];
    for (final d in _steps) {
      final text = d.instructionCtrl.text.trim();
      if (text.isEmpty) continue;
      steps.add(
        RecipeStep(
          id: d.id,
          title: d.titleCtrl.text.trim(),
          instruction: text,
          timerMinutes: int.tryParse(d.timerCtrl.text.trim()),
          tip: d.tipCtrl.text.trim(),
        ),
      );
    }

    final cleanSourceUrl = Recipe.extractFirstUrl(_sourceUrlCtrl.text);
    if (ingredients.isEmpty && cleanSourceUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please include at least one ingredient (or a recipe link).'),
        ),
      );
      return;
    }
    if (steps.isEmpty && cleanSourceUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please include at least one step (or a recipe link).'),
        ),
      );
      return;
    }

    final recipe = Recipe(
      id: widget.existing?.id ?? '',
      cookbookId: _cookbookId,
      title: _titleCtrl.text.trim(),
      subtitle: _subtitleCtrl.text.trim(),
      contributor: _contributorCtrl.text.trim().isEmpty
          ? (cleanSourceUrl.isNotEmpty
              ? Recipe.detectSourcePlatform(cleanSourceUrl)
              : 'Family Kitchen')
          : _contributorCtrl.text.trim(),
      relationship: _relationshipCtrl.text.trim(),
      originYear: int.tryParse(_yearCtrl.text.trim()),
      category: _category,
      occasionTags: _occasions.toList(),
      dietaryTags: _dietary.toList(),
      prepMinutes: int.tryParse(_prepCtrl.text.trim()) ?? 15,
      cookMinutes: int.tryParse(_cookCtrl.text.trim()) ?? 25,
      baseServings: (int.tryParse(_servingsCtrl.text.trim()) ?? 4).clamp(1, 100),
      story: _storyCtrl.text.trim(),
      imageAsset: _selectedPhoto,
      sourceUrl: cleanSourceUrl,
      isFavorite: widget.existing?.isFavorite ?? false,
      ingredients: ingredients,
      steps: steps,
      comments: widget.existing?.comments ?? const [],
      variations: widget.existing?.variations ?? const [],
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    Navigator.pop(context, recipe);
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    if (_uploadingPhoto) return;
    try {
      final picked = await _photoService.pickPhoto(source);
      if (picked == null || !mounted) return;
      setState(() => _uploadingPhoto = true);
      final result = await _photoService.uploadRecipePhoto(
        photo: picked,
        cookbookId: _cookbookId,
        useCloud: widget.useCloud,
      );
      if (!mounted) return;
      setState(() => _uploadingPhoto = false);
      if (result.url != null) {
        setState(() => _selectedPhoto = result.url!);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.uploadedToCloud
                  ? 'Photo uploaded to your family cookbook!'
                  : 'Photo added to this recipe.',
            ),
          ),
        );
      } else if (result.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.errorMessage!)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingPhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not access photo: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final hasCustomPhoto =
        _selectedPhoto.startsWith('http://') ||
        _selectedPhoto.startsWith('https://') ||
        _selectedPhoto.startsWith('data:image/');

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Heirloom Recipe' : 'Add Family Recipe'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _uploadingPhoto ? null : _save,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: ContentFrame(
        maxWidth: 760,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
            children: [
              // Cover photo picker (real iPhone camera / library + presets)
              Text('Cover Photo', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              if (hasCustomPhoto || _uploadingPhoto) ...[
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: _uploadingPhoto
                            ? Container(
                                color: HearthColors.parchment,
                                alignment: Alignment.center,
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(),
                                    SizedBox(height: 10),
                                    Text('Uploading photo…'),
                                  ],
                                ),
                              )
                            : RecipePhoto(
                                imageAsset: _selectedPhoto,
                                title: _titleCtrl.text,
                              ),
                      ),
                    ),
                    if (!_uploadingPhoto)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Remove photo',
                            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                            onPressed: () => setState(() => _selectedPhoto = ''),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!kIsWeb)
                    FilledButton.tonalIcon(
                      onPressed: _uploadingPhoto
                          ? null
                          : () => _pickAndUploadPhoto(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Take Photo'),
                    ),
                  OutlinedButton.icon(
                    onPressed: _uploadingPhoto
                        ? null
                        : () => _pickAndUploadPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(kIsWeb ? 'Upload Photo' : 'Choose from Photos'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Or pick a classic cover style:',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 82,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _photoOption('', 'Monogram'),
                    ...kBundledPhotoAssets.entries.map(
                      (e) => _photoOption(e.value, e.key),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              if (widget.cookbooks.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: widget.cookbooks.any((c) => c.id == _cookbookId)
                      ? _cookbookId
                      : widget.cookbooks.first.id,
                  decoration: const InputDecoration(
                    labelText: 'Cookbook',
                    prefixIcon: Icon(Icons.menu_book_outlined, color: HearthColors.taupe),
                  ),
                  items: widget.cookbooks
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: Color(c.accentColorValue),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(c.name),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _cookbookId = v);
                  },
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Recipe Title *',
                  hintText: "e.g., Aunt Rosa's Apple Crostata",
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _subtitleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Short Subtitle',
                  hintText: 'A warm one-line description',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _contributorCtrl,
                      decoration: const InputDecoration(
                        labelText: 'From Whose Kitchen?',
                        hintText: 'e.g., Grandma Evelyn',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _yearCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Est. Year',
                        hintText: '1974',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: kRecipeCategories.contains(_category)
                          ? _category
                          : kRecipeCategories.first,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: kRecipeCategories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _category = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _relationshipCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Relation',
                        hintText: 'Grandmother',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _prepCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Prep (min)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _cookCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Cook (min)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _servingsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Servings'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _storyCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Family Story & Memory',
                  hintText: 'Where did this recipe come from? Who always asks for it?',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _sourceUrlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Original Link (optional)',
                  hintText: 'Paste a TikTok, Facebook, Instagram, or blog URL',
                  prefixIcon: Icon(Icons.link_rounded, color: HearthColors.taupe),
                ),
              ),
              const SizedBox(height: 20),

              Text('Occasions', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: kOccasionOptions.map((tag) {
                  final selected = _occasions.contains(tag);
                  return FilterChip(
                    label: Text(
                      tag,
                      style: TextStyle(
                        color: selected ? Colors.white : HearthColors.walnut,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    onSelected: (sel) => setState(() {
                      sel ? _occasions.add(tag) : _occasions.remove(tag);
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              Text('Dietary Notes', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: kDietaryOptions.map((tag) {
                  final selected = _dietary.contains(tag);
                  return FilterChip(
                    label: Text(
                      tag,
                      style: TextStyle(
                        color: selected ? Colors.white : HearthColors.walnut,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    onSelected: (sel) => setState(() {
                      sel ? _dietary.add(tag) : _dietary.remove(tag);
                    }),
                  );
                }).toList(),
              ),
              const EditorialDivider(),

              // Ingredients editor
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Ingredients', style: Theme.of(context).textTheme.headlineMedium),
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _ingredients.add(_IngredientDraft(
                        id: 'ing-${DateTime.now().microsecondsSinceEpoch}',
                      ));
                    }),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Row'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < _ingredients.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: HearthColors.parchment.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: HearthColors.divider),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 68,
                              child: TextField(
                                controller: _ingredients[i].qtyCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Qty',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 86,
                              child: TextField(
                                controller: _ingredients[i].unitCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Unit',
                                  hintText: 'cups',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _ingredients[i].nameCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Ingredient',
                                  isDense: true,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _ingredients.length > 1
                                  ? () => setState(() {
                                        final removed = _ingredients.removeAt(i);
                                        removed.dispose();
                                      })
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                              color: HearthColors.taupe,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _ingredients[i].aisle,
                          decoration: const InputDecoration(
                            labelText: 'Grocery Aisle',
                            isDense: true,
                          ),
                          items: kGroceryAisles
                              .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _ingredients[i].aisle = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ),

              const EditorialDivider(),

              // Steps editor
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Directions', style: Theme.of(context).textTheme.headlineMedium),
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _steps.add(_StepDraft(
                        id: 'step-${DateTime.now().microsecondsSinceEpoch}',
                      ));
                    }),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Step'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: HearthColors.parchment.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: HearthColors.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Step ${i + 1}',
                              style: HearthTheme.serifDisplay(
                                fontSize: 16,
                                color: HearthColors.terracotta,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: _steps.length > 1
                                  ? () => setState(() {
                                        final removed = _steps.removeAt(i);
                                        removed.dispose();
                                      })
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                              color: HearthColors.taupe,
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _steps[i].titleCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Step Title (optional)',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: TextField(
                                controller: _steps[i].timerCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Timer (m)',
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _steps[i].instructionCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Instruction',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _steps[i].tipCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Kitchen Tip (optional)',
                            isDense: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.bookmark_added_rounded),
                  label: Text(isEditing ? 'Save Changes' : 'Add to Family Cookbook'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoOption(String asset, String label) {
    final selected = _selectedPhoto == asset;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: () => setState(() => _selectedPhoto = asset),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 96,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? HearthColors.terracotta : HearthColors.divider,
              width: selected ? 2.4 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RecipePhoto(imageAsset: asset, title: label),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
                  color: HearthColors.espresso.withValues(alpha: 0.62),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (selected)
                const Positioned(
                  top: 4,
                  right: 4,
                  child: CircleAvatar(
                    radius: 10,
                    backgroundColor: HearthColors.terracotta,
                    child: Icon(Icons.check_rounded, size: 13, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
