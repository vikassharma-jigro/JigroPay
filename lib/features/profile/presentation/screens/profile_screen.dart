import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jigrotech/core/constants/app_assets.dart';
import 'package:jigrotech/core/mixins/safe_set_state_mixin.dart';
import 'package:jigrotech/core/mixins/ui_feedback_mixin.dart';
import 'package:jigrotech/core/services/biometric_service.dart';
import 'package:jigrotech/core/services/storage_service.dart';
import 'package:jigrotech/core/widgets/app_button.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/widgets/cms_bottom_sheet.dart';
import '../../../../core/widgets/custom_dialogs.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onNavigateTab});

  final ValueChanged<int>? onNavigateTab;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with UiFeedbackMixin, SafeSetStateMixin {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthCubit>().fetchProfile();
    });

    appLock = _storageService.appLock;
  }

  void _confirmLogout(BuildContext context) {
    showLogoutDialog(
      context,
      onLogout: () async {
        await context.read<AuthCubit>().logout();
        if (context.mounted) {
          context.go('/login');
        }
      },
    );
  }

  //. AppLock
  bool appLock = false;

  final BiometricService _biometricService = BiometricService();
  final StorageService _storageService = StorageService.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.light,
      appBar: AppBar(
        backgroundColor: AppColors.light,
        centerTitle: true,
        title: const Text(
          'My Profile',
          style: TextStyle(color: AppColors.black, fontWeight: FontWeight.w600),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<AuthCubit>().fetchProfile(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              SizedBox(height: 40),
              _buildHeader(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),

                  // Options
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 32.0,
                        horizontal: 20.0,
                      ),
                      child: Column(
                        children: [
                          // Update Profile
                          _buildListItem(
                            icon: AppAssets.profileIcon,
                            iconColor: AppColors.primary,
                            title: "Update Profile",
                            subtitle: "Update your personal information",
                            onTap: () {
                              final state = context.read<AuthCubit>().state;
                              if (state is AuthAuthenticated) {
                                _showEditProfileModal(
                                  context,
                                  state.user.name,
                                  state.user.email ?? '',
                                  state.user.profileImageUrl,
                                  state.user.phone,
                                );
                              } else {
                                _showEditProfileModal(
                                  context,
                                  '',
                                  '',
                                  null,
                                  '',
                                );
                              }
                            },
                          ),

                          // Transaction History
                          _buildListItem(
                            icon: AppAssets.historyIcon,
                            iconColor: AppColors.primary,
                            title: "Transaction History",
                            subtitle: "View your transactions",
                            onTap: () {
                              if (widget.onNavigateTab != null) {
                                widget.onNavigateTab!(2);
                              }
                            },
                          ),

                          _buildListItem(
                            icon: AppAssets.termsConditions,
                            iconColor: AppColors.primary,
                            title: "Terms & Conditions",
                            subtitle: "Review our terms.",
                            onTap: () => CmsBottomSheet.show(
                              context,
                              title: "Terms & Conditions",
                              pageKey: "terms_conditions",
                            ),
                          ),
                          _buildListItem(
                            icon: AppAssets.privacyPolicy,
                            iconColor: AppColors.primary,
                            title: "Privacy & Policy",
                            subtitle: "Learn about data privacy.",
                            onTap: () => CmsBottomSheet.show(
                              context,
                              title: "Privacy Policy",
                              pageKey: "privacy_policy",
                            ),
                          ),

                          // App Lock
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SvgPicture.asset(
                                AppAssets.appLock,
                                colorFilter: ColorFilter.mode(
                                  AppColors.primary,
                                  BlendMode.srcIn,
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'App Lock',
                                      style: const TextStyle(
                                        color: AppColors.black,
                                        fontSize: 16,
                                        fontFamily: AppTypography.outfitBold,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Secure your app.',
                                      style: const TextStyle(
                                        color: AppColors.grey,
                                        fontSize: 12,
                                        fontFamily: AppTypography.outfitRegular,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                inactiveThumbColor: AppColors.white,
                                activeThumbColor: AppColors.primary,
                                value: appLock,
                                onChanged: (isAppLocked) async {
                                  if (isAppLocked) {
                                    // Try to authenticate first
                                    final isAuthenticated =
                                        await _biometricService.authenticate();
                                    debugPrint(
                                      "Is Authenticated : $isAuthenticated",
                                    );

                                    // Failed to authenticate
                                    if (!isAuthenticated) {
                                      showErrorToast(
                                        "Failed to authenticate the lock. Please try again.",
                                      );
                                      safeSetState(() {
                                        appLock = false;
                                      });
                                      return;
                                    }

                                    // Authentication Successful
                                    await Future.delayed(
                                      const Duration(milliseconds: 500),
                                    );
                                  }

                                  await _storageService.setAppLock(
                                    value: isAppLocked,
                                  );

                                  safeSetState(() {
                                    appLock = isAppLocked;
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Divider(
                            color: Colors.grey.shade200,
                            thickness: 1,
                            height: 1,
                          ),
                          const SizedBox(height: 12),

                          _buildListItem(
                            icon: AppAssets.logout,
                            iconColor: Colors.red,
                            title: "Logout",
                            subtitle: "Log out of your account",
                            onTap: () => _confirmLogout(context),
                            isLast: true,
                          ),
                        ],
                      ),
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

  Widget _buildHeader() {
    return Column(
      children: [
        // User Info Section
        BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            String name = "User Name";
            String phone = "";
            String? profileImg;

            if (state is AuthAuthenticated) {
              final user = state.user;
              name = user.name.isNotEmpty ? user.name : "User Name";
              phone = user.phone;
              profileImg = user.profileImageUrl;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.pink,
                    border: Border.all(color: AppColors.white, width: 3),
                  ),
                  child: ClipOval(
                    child: (profileImg != null && profileImg.startsWith('http'))
                        ? Image.network(
                            profileImg,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Image.asset(AppAssets.profile),
                          )
                        : Image.asset(AppAssets.profile),
                  ),
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 20,
                    fontFamily: AppTypography.outfitBold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    phone.startsWith('+') ? phone : "+91 $phone",
                    style: TextStyle(
                      color: AppColors.black.withValues(alpha: 0.8),
                      fontSize: 14,
                      fontFamily: AppTypography.outfitMedium,
                    ),
                  ),
                ],
                // if (email.isNotEmpty) ...[
                //   const SizedBox(height: 2),
                //   Text(
                //     email,
                //     maxLines: 1,
                //     overflow: TextOverflow.ellipsis,
                //     style: const TextStyle(
                //       color: AppColors.grey,
                //       fontSize: 12,
                //       fontFamily: AppTypography.outfitRegular,
                //     ),
                //   ),
                // ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildListItem({
    required String icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.only(bottom: isLast ? 0.0 : 12.0),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  icon,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 16,
                          fontFamily: AppTypography.outfitBold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 12,
                          fontFamily: AppTypography.outfitRegular,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.black,
                  size: 20,
                ),
              ],
            ),
            if (!isLast) ...[
              const SizedBox(height: 12),
              Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
            ],
          ],
        ),
      ),
    );
  }

  void _showEditProfileModal(
    BuildContext context,
    String currentName,
    String currentEmail,
    String? currentAvatarUrl,
    String currentMobile,
  ) {
    final nameController = TextEditingController(
      text: currentName == "User Name" ? "" : currentName,
    );
    final emailController = TextEditingController(text: currentEmail);
    final mobileNumber = currentMobile;
    String? selectedImagePath;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 25,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 25,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Center(
                      child: Text(
                        "Update Profile",
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 20,
                          fontFamily: AppTypography.outfitBold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                            child: ClipOval(
                              child: Builder(
                                builder: (context) {
                                  if (selectedImagePath != null &&
                                      selectedImagePath!.isNotEmpty) {
                                    return Image.file(
                                      File(selectedImagePath!),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Image.asset(AppAssets.profile),
                                    );
                                  }
                                  if (currentAvatarUrl != null &&
                                      currentAvatarUrl.isNotEmpty &&
                                      currentAvatarUrl.startsWith('http')) {
                                    return Image.network(
                                      currentAvatarUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Image.asset(AppAssets.profile),
                                    );
                                  }
                                  return Image.asset(AppAssets.profile);
                                },
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: () async {
                                final ImagePicker picker = ImagePicker();
                                final XFile? image = await picker.pickImage(
                                  source: ImageSource.gallery,
                                );
                                if (image != null) {
                                  setModalState(() {
                                    selectedImagePath = image.path;
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppColors.secondary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: AppColors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    Center(
                      child: Text(
                        currentName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppTypography.outfitMedium,
                        ),
                      ),
                    ),
                    Center(
                      child: Text(
                        "+91 $mobileNumber",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.grey,
                          fontFamily: AppTypography.outfitMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      "Full Name",
                      style: TextStyle(
                        fontFamily: AppTypography.outfitMedium,
                        color: AppColors.black,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      keyboardType: TextInputType.name,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z\s]'),
                        ),
                        LengthLimitingTextInputFormatter(40),
                      ],
                      decoration: InputDecoration(
                        hintText: "Enter full name",
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      "Email Address",
                      style: TextStyle(
                        fontFamily: AppTypography.outfitMedium,
                        color: AppColors.black,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      inputFormatters: [LengthLimitingTextInputFormatter(50)],
                      readOnly: true,
                      decoration: InputDecoration(
                        hintText: "Enter email address",
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: isSubmitting
                          ? const Center(
                              child: CircularProgressIndicator.adaptive(),
                            )
                          : AppButton(
                              label: 'Update Profile',
                              onPressed: () async {
                                final name = nameController.text.trim();
                                final email = emailController.text.trim();

                                final nameReg = RegExp(r'^[a-zA-Z\s]+$');
                                final emailReg = RegExp(
                                  r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                                );

                                if (name.isEmpty) {
                                  showErrorToast("Please enter your full name");
                                  return;
                                }
                                if (!nameReg.hasMatch(name)) {
                                  showErrorToast(
                                    "Please enter a valid name (alphabets only)",
                                  );
                                  return;
                                }
                                if (name.length < 2) {
                                  showErrorToast(
                                    "Name must be at least 2 characters long",
                                  );
                                  return;
                                }
                                if (email.isEmpty) {
                                  showErrorToast(
                                    "Please enter your email address",
                                  );
                                  return;
                                }
                                if (!emailReg.hasMatch(email)) {
                                  showErrorToast(
                                    "Please enter a valid email address",
                                  );
                                  return;
                                }

                                setModalState(() => isSubmitting = true);

                                final success = await context
                                    .read<AuthCubit>()
                                    .updateProfile(
                                      name: name,
                                      email: email,
                                      profileImage: selectedImagePath,
                                    );

                                if (ctx.mounted) {
                                  setModalState(() => isSubmitting = false);
                                  if (success) {
                                    showLoadingToast(
                                      "Profile updated successfully",
                                    );
                                    Navigator.pop(ctx);
                                  } else {
                                    showErrorToast("Failed to update profile");
                                  }
                                }
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
