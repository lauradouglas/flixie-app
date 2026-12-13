import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class PickFineTuneSheet extends StatefulWidget {
  const PickFineTuneSheet(
      {super.key,
      required this.avoid,
      required this.rewatches,
      required this.rentals,
      required this.canRent});
  final Set<String> avoid;
  final bool rewatches, rentals, canRent;
  @override
  State<PickFineTuneSheet> createState() => _PickFineTuneSheetState();
}

class _PickFineTuneSheetState extends State<PickFineTuneSheet> {
  late final avoid = Set<String>.of(widget.avoid);
  late bool rewatches = widget.rewatches, rentals = widget.rentals;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Expanded(
                              child: Text('Fine tune your picks',
                                  style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800))),
                          IconButton(
                              tooltip: 'Close fine tune',
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close))
                        ]),
                        const SizedBox(height: 16),
                        const Text('Anything to avoid?',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        LayoutBuilder(builder: (context, constraints) {
                          final columns = constraints.maxWidth < 330 ||
                                  MediaQuery.textScalerOf(context).scale(14) >
                                      20
                              ? 1
                              : 2;
                          return Wrap(spacing: 8, runSpacing: 8, children: [
                            for (final concern in {
                              'horror': 'Horror',
                              'violence': 'Graphic violence',
                              'bleak': 'Bleak tone',
                              'heavy': 'Heavy themes'
                            }.entries)
                              SizedBox(
                                  width: (constraints.maxWidth -
                                          (columns - 1) * 8) /
                                      columns,
                                  child: Material(
                                      color: context.colors.background,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          side: BorderSide(
                                              color:
                                                  context.colors.tabBarBorder)),
                                      child: CheckboxListTile(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 6),
                                          controlAffinity:
                                              ListTileControlAffinity.leading,
                                          title: Text(concern.value,
                                              style: const TextStyle(
                                                  fontSize: 14)),
                                          value: avoid.contains(concern.key),
                                          onChanged: (selected) => setState(() {
                                                selected == true
                                                    ? avoid.add(concern.key)
                                                    : avoid.remove(concern.key);
                                              })))),
                          ]);
                        }),
                        const SizedBox(height: 12),
                        Text(
                            'These checks have limited coverage. Titles we can’t check are left out when you choose an avoidance.',
                            style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: context.colors.medium)),
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Divider(height: 1)),
                        SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Include rewatches',
                                style: TextStyle(fontSize: 14)),
                            value: rewatches,
                            onChanged: (value) =>
                                setState(() => rewatches = value)),
                        if (widget.canRent)
                          SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Include paid rentals',
                                  style: TextStyle(fontSize: 14)),
                              value: rentals,
                              onChanged: (value) =>
                                  setState(() => rentals = value)),
                      ]))),
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(children: [
                TextButton(
                    onPressed: () => setState(() {
                          avoid.clear();
                          rewatches = false;
                          rentals = false;
                        }),
                    child: const Text('Reset')),
                const SizedBox(width: 20),
                Expanded(
                    child: FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            backgroundColor: const Color(0xffb694f5),
                            foregroundColor: const Color(0xff181323)),
                        onPressed: () =>
                            Navigator.pop(context, (avoid, rewatches, rentals)),
                        child: const Text('Apply'))),
              ])),
        ]),
      );
}
