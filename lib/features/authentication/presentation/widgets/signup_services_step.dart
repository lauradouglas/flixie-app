import 'signup_account_choices.dart';
import 'signup_country_field.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../controllers/signup_services_controller.dart';

class SignupServicesStep extends StatelessWidget {
  const SignupServicesStep(
      {super.key,
      required this.controller,
      required this.search,
      required this.onCountry});
  final SignupServicesController controller;
  final TextEditingController search;
  final VoidCallback onCountry;

  @override
  Widget build(BuildContext context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _watching(context));
  List<Widget> _watching(BuildContext context) => [
        if (controller.loading)
          const Center(child: CircularProgressIndicator())
        else ...[
          SignupCountryField(
              country: controller.country,
              onPressed: controller.busy || controller.countries.isEmpty
                  ? null
                  : onCountry),
          if (controller.servicesLoading)
            Padding(
                padding: const EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(
                    semanticsLabel:
                        'Loading streaming services for ${controller.country?.name}')),
          if (controller.servicesUnavailable && controller.error == null)
            const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Text(
                    'Couldn’t load streaming services. You can still save your country.')),
          if (controller.error != null || controller.servicesUnavailable)
            TextButton(
                onPressed: controller.busy ? null : controller.load,
                child: const Text('Retry setup')),
          const SizedBox(height: 8),
          if (controller.country != null &&
              controller.countryOnly &&
              !controller.servicesLoading &&
              !controller.servicesUnavailable &&
              controller.error == null)
            Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                    'We don’t have streaming listings for ${controller.country!.name} yet. You can still save your country.')),
          if (controller.country != null && !controller.countryOnly) ...[
            const SizedBox(height: 16),
            Text('Streaming services (optional)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
                controller: search,
                onChanged: controller.changeProviderQuery,
                decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    labelText: 'Search streaming services',
                    prefixIcon: Icon(Icons.search))),
            const SizedBox(height: 12),
            for (final provider in controller.visibleProviders)
              Padding(
                key: ValueKey(provider.id),
                padding: const EdgeInsets.only(bottom: 1),
                child: Material(
                  animationDuration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  color: controller.selectedProviders.contains(provider.id)
                      ? context.colors.surfaceElevated
                      : context.colors.background,
                  clipBehavior: Clip.antiAlias,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: CheckboxListTile.adaptive(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    value: controller.selectedProviders.contains(provider.id),
                    secondary: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: provider.logoPath.isEmpty
                          ? const SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(Icons.tv_outlined))
                          : Image.network(provider.logoUrl,
                              width: 36,
                              height: 36,
                              errorBuilder: (_, __, ___) => const SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(Icons.tv_outlined))),
                    ),
                    title: Text(provider.providerName),
                    onChanged: controller.busy
                        ? null
                        : (selected) => controller.selectProvider(
                            provider.id, selected == true),
                  ),
                ),
              ),
            if (controller.canShowMore)
              TextButton(
                  onPressed: controller.showAllServices,
                  child: const Text('Show all services')),
            if (controller.visibleProviders.isEmpty)
              const Text(
                  'No matching services. You can continue without selecting one.'),
            TextButton(
                onPressed: controller.busy ? null : controller.clearProviders,
                child: const Text('I don’t use streaming services')),
            Text('Availability by JustWatch via TMDB',
                style: Theme.of(context).textTheme.bodySmall),
          ],
          if (!controller.servicesLoading)
            SignupAccountChoices(
                key: ValueKey((controller.userId, controller.country?.id)),
                controller: controller),
        ],
      ];
}
