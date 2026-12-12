import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class RoleChoiceCard extends StatelessWidget {
  const RoleChoiceCard({
    required this.owner,
    required this.selected,
    required this.onTap,
    super.key,
  });
  final bool owner, selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? mintDeep : white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? teal : lightGrey,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            spacing: 12,
            children: [
              Icon(
                owner ? Icons.storefront_outlined : Icons.person_outline,
                size: 30,
                color: tealDark,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      owner ? 'I own a shop' : 'I am a customer',
                      style: const TextStyle(
                        color: navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      owner
                          ? 'Manage sales, stock and udhaar'
                          : 'See your purchases and balance',
                      style: const TextStyle(color: slate, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected ? teal : mutedGrey,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
