import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/theme_database.dart';

import 'favorites_page.dart';
import 'saved_cars_page.dart';
import '../widgets/require_auth.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
  });

  @override
  State<ProfilePage> createState() =>
      _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  AppUser? get user => AuthService.currentUser.value;

  bool get isSignedIn => user != null;

  String get name => user?.name ?? 'Guest User';
  String get email => user?.email ?? '';
  String get phone => user?.phone ?? '';

  bool rentalNotifications = true;
  bool offerNotifications = true;

  @override
  void initState() {
    super.initState();

    AuthService.currentUser.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    AuthService.currentUser.removeListener(_onUserChanged);

    super.dispose();
  }

  void _onUserChanged() {
    if (mounted) setState(() {});
  }

  Future<void> signIn() async {
    await requireAuth(context);
  }

  Future<void> logout() async {
    final bool? confirmed =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can sign in again any time to see your rentals and favorites.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await AuthService.logout();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You have been logged out.')),
    );
  }

  Future<void> openPersonalInformation() async {
    final nameController =
        TextEditingController(
      text: name,
    );

    final emailController =
        TextEditingController(
      text: email,
    );

    final phoneController =
        TextEditingController(
      text: phone,
    );

    final bool? saved =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        final bool isDark =
            Theme.of(dialogContext)
                    .brightness ==
                Brightness.dark;

        return AlertDialog(
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              22,
            ),
          ),
          title:
              const Row(
            children: [
              Icon(
                Icons.person_outline,
                color:
                    Colors.indigo,
              ),
              SizedBox(
                width: 10,
              ),
              Text(
                'Personal Information',
              ),
            ],
          ),
          content:
              SingleChildScrollView(
            child:
                Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                TextField(
                  controller:
                      nameController,
                  textCapitalization:
                      TextCapitalization.words,
                  decoration:
                      InputDecoration(
                    labelText:
                        'Full Name',
                    prefixIcon:
                        const Icon(
                      Icons.person_outline,
                      color:
                          Colors.indigo,
                    ),
                    filled:
                        true,
                    fillColor:
                        isDark
                            ? Colors
                                .grey
                                .shade800
                            : Colors
                                .grey
                                .shade50,
                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                TextField(
                  controller:
                      emailController,
                  keyboardType:
                      TextInputType.emailAddress,
                  decoration:
                      InputDecoration(
                    labelText:
                        'Email',
                    prefixIcon:
                        const Icon(
                      Icons.email_outlined,
                      color:
                          Colors.indigo,
                    ),
                    filled:
                        true,
                    fillColor:
                        isDark
                            ? Colors
                                .grey
                                .shade800
                            : Colors
                                .grey
                                .shade50,
                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                TextField(
                  controller:
                      phoneController,
                  keyboardType:
                      TextInputType.phone,
                  decoration:
                      InputDecoration(
                    labelText:
                        'Phone Number',
                    prefixIcon:
                        const Icon(
                      Icons.phone_outlined,
                      color:
                          Colors.indigo,
                    ),
                    filled:
                        true,
                    fillColor:
                        isDark
                            ? Colors
                                .grey
                                .shade800
                            : Colors
                                .grey
                                .shade50,
                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child:
                  const Text(
                'Cancel',
              ),
            ),

            ElevatedButton.icon(
              onPressed:
                  () async {
                final enteredName =
                    nameController
                        .text
                        .trim();

                if (enteredName.isEmpty) {
                  ScaffoldMessenger.of(
                    dialogContext,
                  ).showSnackBar(
                    const SnackBar(
                      content:
                          Text(
                        'Please enter your name.',
                      ),
                    ),
                  );

                  return;
                }

                try {
                  await AuthService.updateProfile(
                    name: enteredName,
                    email: emailController.text,
                    phone: phoneController.text,
                  );
                } on ApiException catch (error) {
                  if (!dialogContext.mounted) return;

                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(error.message),
                      backgroundColor: Colors.red.shade700,
                    ),
                  );

                  return;
                }

                if (!dialogContext.mounted) {
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              icon:
                  const Icon(
                Icons.save_outlined,
              ),
              label:
                  const Text(
                'Save',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    Colors.indigo,
                foregroundColor:
                    Colors.white,
              ),
            ),
          ],
        );
      },
    );

    if (saved == true) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content:
              Text(
            'Profile information saved.',
          ),
        ),
      );
    }

    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
  }

  void openFavorites() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (
          context,
        ) =>
            const FavoritesPage(),
      ),
    );
  }

  void openRentalHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (
          context,
        ) =>
            const SavedCarsPage(),
      ),
    );
  }

  void openNotifications() {
    showDialog(
      context: context,
      builder: (
        dialogContext,
      ) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  22,
                ),
              ),
              title:
                  const Row(
                children: [
                  Icon(
                    Icons
                        .notifications_outlined,
                    color:
                        Colors.orange,
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Notifications',
                  ),
                ],
              ),
              content:
                  Column(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding:
                        EdgeInsets.zero,
                    title:
                        const Text(
                      'Rental Updates',
                    ),
                    subtitle:
                        const Text(
                      'Booking and rental status alerts',
                    ),
                    value:
                        rentalNotifications,
                    onChanged:
                        (
                      value,
                    ) {
                      setDialogState(
                        () {
                          rentalNotifications =
                              value;
                        },
                      );
                    },
                  ),

                  SwitchListTile(
                    contentPadding:
                        EdgeInsets.zero,
                    title:
                        const Text(
                      'Offers',
                    ),
                    subtitle:
                        const Text(
                      'Special deals and promotions',
                    ),
                    value:
                        offerNotifications,
                    onChanged:
                        (
                      value,
                    ) {
                      setDialogState(
                        () {
                          offerNotifications =
                              value;
                        },
                      );
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child:
                      const Text(
                    'Done',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ------------------------------------------------------------
  // APPEARANCE
  // ------------------------------------------------------------

  Future<void> openAppearance() async {
    await showDialog(
      context: context,
      builder: (
        dialogContext,
      ) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable:
              ThemeDatabase.themeNotifier,
          builder: (
            context,
            currentTheme,
            child,
          ) {
            return AlertDialog(
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  22,
                ),
              ),

              title:
                  const Row(
                children: [
                  Icon(
                    Icons.dark_mode_outlined,
                    color:
                        Colors.deepPurple,
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Appearance',
                  ),
                ],
              ),

              content:
                  Column(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  themeOption(
                    dialogContext:
                        dialogContext,
                    icon:
                        Icons.light_mode_outlined,
                    title:
                        'Light mode',
                    subtitle:
                        'Use the light appearance',
                    mode:
                        ThemeMode.light,
                    currentTheme:
                        currentTheme,
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  themeOption(
                    dialogContext:
                        dialogContext,
                    icon:
                        Icons.dark_mode_outlined,
                    title:
                        'Dark mode',
                    subtitle:
                        'Use the dark appearance',
                    mode:
                        ThemeMode.dark,
                    currentTheme:
                        currentTheme,
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child:
                      const Text(
                    'Close',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted) {
      return;
    }

    setState(() {});
  }

  Widget themeOption({
    required BuildContext dialogContext,
    required IconData icon,
    required String title,
    required String subtitle,
    required ThemeMode mode,
    required ThemeMode currentTheme,
  }) {
    final bool selected =
        currentTheme == mode;

    return Material(
      color:
          selected
              ? Colors.deepPurple
                  .withValues(
                  alpha: 0.10,
                )
              : Colors.transparent,
      borderRadius:
          BorderRadius.circular(
        14,
      ),
      child:
          ListTile(
        shape:
            RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(
            14,
          ),
        ),

        leading:
            Container(
          height: 42,
          width: 42,
          decoration:
              BoxDecoration(
            color:
                Colors.deepPurple
                    .withValues(
              alpha:
                  selected
                      ? 0.18
                      : 0.08,
            ),
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          child:
              Icon(
            icon,
            color:
                Colors.deepPurple,
          ),
        ),

        title:
            Text(
          title,
          style:
              TextStyle(
            fontWeight:
                selected
                    ? FontWeight.bold
                    : FontWeight.w500,
          ),
        ),

        subtitle:
            Text(
          subtitle,
          style:
              const TextStyle(
            fontSize: 12,
          ),
        ),

        trailing:
            selected
                ? const Icon(
                    Icons.check_circle,
                    color:
                        Colors.deepPurple,
                  )
                : const Icon(
                    Icons
                        .radio_button_unchecked,
                  ),

        onTap:
            () async {
          await ThemeDatabase
              .setThemeMode(
            mode,
          );

          if (!dialogContext.mounted) {
            return;
          }

          Navigator.pop(
            dialogContext,
          );
        },
      ),
    );
  }

  Widget settingTile({
    required IconData icon,
    required String title,
    required Color accentColor,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      decoration:
          BoxDecoration(
        color:
            isDark
                ? Theme.of(context)
                    .colorScheme
                    .surfaceContainer
                : Colors.white,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha:
                  isDark
                      ? 0.15
                      : 0.035,
            ),
            blurRadius:
                8,
            offset:
                const Offset(
              0,
              3,
            ),
          ),
        ],
      ),
      child:
          ListTile(
        onTap:
            onTap,
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal:
              14,
          vertical:
              4,
        ),
        leading:
            Container(
          height:
              44,
          width:
              44,
          decoration:
              BoxDecoration(
            color:
                accentColor.withValues(
              alpha: 0.12,
            ),
            borderRadius:
                BorderRadius.circular(
              13,
            ),
          ),
          child:
              Icon(
            icon,
            color:
                accentColor,
            size:
                23,
          ),
        ),
        title:
            Text(
          title,
          style:
              const TextStyle(
            fontWeight:
                FontWeight.w600,
            fontSize:
                15,
          ),
        ),
        subtitle:
            subtitle == null
                ? null
                : Text(
                    subtitle,
                    style:
                        TextStyle(
                      color:
                          Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                      fontSize:
                          12,
                    ),
                  ),
        trailing:
            Container(
          height:
              30,
          width:
              30,
          decoration:
              BoxDecoration(
            color:
                accentColor.withValues(
              alpha: 0.08,
            ),
            shape:
                BoxShape.circle,
          ),
          child:
              Icon(
            Icons.arrow_forward_ios,
            size:
                13,
            color:
                accentColor,
          ),
        ),
      ),
    );
  }

  Widget profileHeader() {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        20,
      ),
      decoration:
          BoxDecoration(
        gradient:
            const LinearGradient(
          colors: [
            Color(
              0xFF3949AB,
            ),
            Color(
              0xFF5C6BC0,
            ),
          ],
          begin:
              Alignment.topLeft,
          end:
              Alignment.bottomRight,
        ),
        borderRadius:
            BorderRadius.circular(
          24,
        ),
      ),
      child:
          Column(
        children: [
          const CircleAvatar(
            radius:
                42,
            backgroundColor:
                Colors.white,
            child:
                Icon(
              Icons.person,
              size:
                  48,
              color:
                  Colors.indigo,
            ),
          ),

          const SizedBox(
            height: 14,
          ),

          Text(
            name,
            style:
                const TextStyle(
              color:
                  Colors.white,
              fontSize:
                  21,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            isSignedIn
                ? 'Car Rental Customer'
                : 'Browsing as a guest',
            style:
                const TextStyle(
              color:
                  Colors.white70,
              fontSize:
                  14,
            ),
          ),

          if (!isSignedIn) ...[
            const SizedBox(
              height: 16,
            ),

            ElevatedButton.icon(
              onPressed: signIn,
              icon: const Icon(
                Icons.login,
              ),
              label: const Text(
                'Sign in or create account',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.indigo,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    14,
                  ),
                ),
              ),
            ),
          ],

          if (email.isNotEmpty) ...[
            const SizedBox(
              height: 8,
            ),

            Text(
              email,
              style:
                  const TextStyle(
                color:
                    Colors.white70,
                fontSize:
                    12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget sectionTitle(
    String title,
  ) {
    return Align(
      alignment:
          Alignment.centerLeft,
      child:
          Text(
        title,
        style:
            TextStyle(
          color:
              Theme.of(context)
                  .colorScheme
                  .onSurface,
          fontSize:
              18,
          fontWeight:
              FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final ThemeMode currentMode =
        ThemeDatabase.themeNotifier.value;

    return Scaffold(
      backgroundColor:
          Theme.of(context)
              .colorScheme
              .surface,

      appBar:
          AppBar(
        title:
            const Text(
          'Profile',
        ),
        centerTitle:
            true,
        backgroundColor:
            Colors.indigo,
        foregroundColor:
            Colors.white,
        elevation:
            0,
      ),

      body:
          SingleChildScrollView(
                  padding:
                      const EdgeInsets.all(
                    16,
                  ),
                  child:
                      Column(
                    children: [
                      profileHeader(),

                      const SizedBox(
                        height: 22,
                      ),

                      sectionTitle(
                        'Account',
                      ),

                      const SizedBox(
                        height: 12,
                      ),

                      if (isSignedIn)
                      settingTile(
                        icon:
                            Icons.person_outline,
                        title:
                            'Personal Information',
                        subtitle:
                            'Name and contact details',
                        accentColor:
                            Colors.blue,
                        onTap:
                            openPersonalInformation,
                      ),

                      settingTile(
                        icon:
                            Icons.favorite_border,
                        title:
                            'Favorites',
                        subtitle:
                            'Your saved cars',
                        accentColor:
                            Colors.redAccent,
                        onTap:
                            openFavorites,
                      ),

                      settingTile(
                        icon:
                            Icons.history,
                        title:
                            'Rental History',
                        subtitle:
                            'Previous rental activity',
                        accentColor:
                            Colors.orange,
                        onTap:
                            openRentalHistory,
                      ),

                      const SizedBox(
                        height: 12,
                      ),

                      sectionTitle(
                        'Settings',
                      ),

                      const SizedBox(
                        height: 12,
                      ),

                      settingTile(
                        icon:
                            Icons.notifications_none,
                        title:
                            'Notifications',
                        accentColor:
                            Colors.amber.shade700,
                        onTap:
                            openNotifications,
                      ),

                      settingTile(
                        icon:
                            currentMode ==
                                    ThemeMode.dark
                                ? Icons.dark_mode
                                : Icons.light_mode,
                        title:
                            'Appearance',
                        subtitle:
                            ThemeDatabase
                                .getThemeName(
                          currentMode,
                        ),
                        accentColor:
                            Colors.deepPurple,
                        onTap:
                            openAppearance,
                      ),

                      if (isSignedIn) ...[
                        const SizedBox(
                          height: 12,
                        ),

                        settingTile(
                          icon:
                              Icons.logout,
                          title:
                              'Log out',
                          subtitle:
                              email,
                          accentColor:
                              Colors.red,
                          onTap:
                              logout,
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}