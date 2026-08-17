import 'package:flutter/material.dart';
import 'package:animations/animations.dart';
//import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
//import 'dart:math' as math;
import '../utils/theme_utils.dart';
import '../data/role_data.dart';

class WelcomeCard extends StatelessWidget {
  final String role;
  
  const WelcomeCard({
    super.key,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: 3,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0.9),
              Colors.white.withOpacity(0.7),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Welcome to Officified!",
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: ThemeUtils.getRoleColor(role).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: ThemeUtils.getRoleColor(role)),
                        ),
                        child: Text(
                          role,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: ThemeUtils.getRoleColor(role),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  radius: 30,
                  backgroundColor: ThemeUtils.getRoleColor(role).withOpacity(0.2),
                  child: Icon(
                    ThemeUtils.getRoleIcon(role),
                    color: ThemeUtils.getRoleColor(role),
                    size: 30,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Today's Overview",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        QuickStatsWidget(role: role),
                      ],
                    ),
                  ),
                  Lottie.asset(
                    'assets/introduction.json',
                    height: 150,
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

class QuickStatsWidget extends StatelessWidget {
  final String role;
  
  const QuickStatsWidget({
    super.key,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final stats = RoleData.getStatsForRole(role);
    return Expanded(
      child: ListView(
        children: stats.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: ThemeUtils.getRoleColor(role).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    entry.value.icon,
                    color: ThemeUtils.getRoleColor(role),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        entry.value.value,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class PageIndicator extends StatelessWidget {
  final String role;
  final PageController pageController;
  final int currentPage;
  
  const PageIndicator({
    super.key,
    required this.role,
    required this.pageController,
    required this.currentPage,
  });

  @override
  Widget build(BuildContext context) {
    final widgets = RoleData.getWidgetsForRole(role);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(widgets.length, (index) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          height: 8,
          width: currentPage == index ? 24 : 8,
          decoration: BoxDecoration(
            color: currentPage == index 
                ? ThemeUtils.getRoleColor(role)
                : Colors.white.withOpacity(0.5),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

// Simplified WidgetCarousel with reduced animation complexity
class WidgetCarousel extends StatelessWidget {
  final String role;
  final PageController pageController;
  final AnimationController animationController;
  
  const WidgetCarousel({
    super.key,
    required this.role,
    required this.pageController,
    required this.animationController,
  });

  @override
  Widget build(BuildContext context) {
    final widgets = RoleData.getWidgetsForRole(role);
    final icons = RoleData.getIconsForWidgets(role);

    return PageView.builder(
      controller: pageController,
      itemCount: widgets.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: OpenContainer(
            closedElevation: 6,
            closedColor: Colors.transparent,
            openColor: ThemeUtils.getRoleColor(role).withOpacity(0.05),
            transitionDuration: const Duration(milliseconds: 500),
            closedBuilder: (context, openContainer) => GestureDetector(
              onTap: openContainer,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ThemeUtils.getColorForWidget(index),
                      ThemeUtils.getColorForWidget(index).withOpacity(0.7),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ThemeUtils.getColorForWidget(index).withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      icons[index],
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      widgets[index],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      ThemeUtils.getDescriptionForWidget(widgets[index]),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const Spacer(),
                    const Align(
                      alignment: Alignment.bottomRight,
                      child: CircleAvatar(
                        backgroundColor: Colors.white30,
                        child: Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            openBuilder: (context, closeContainer) => DetailPage(
              title: widgets[index],
              icon: icons[index],
              color: ThemeUtils.getColorForWidget(index),
              description: ThemeUtils.getDescriptionForWidget(widgets[index]),
            ),
          ),
        );
      },
    );
  }
}

class DetailPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String description;
  
  const DetailPage({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: color,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: color.withOpacity(0.5),
            ),
            const SizedBox(height: 20),
            Text(
              "Details for $title",
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}