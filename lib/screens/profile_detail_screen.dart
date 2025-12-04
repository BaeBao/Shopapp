import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class ProfileDetailScreen extends StatelessWidget {
  final Map<String, dynamic> userInfo;
  final int? daysSinceCreation;
  final VoidCallback onExportPdf;

  const ProfileDetailScreen({
    super.key,
    required this.userInfo,
    this.daysSinceCreation,
    required this.onExportPdf,
  });

  String getDetailedTimeSinceCreation() {
    if (userInfo['created_at'] == null) return 'N/A';
    try {
      final createdDt = DateTime.parse(userInfo['created_at'].toString());
      final now = DateTime.now();
      final diff = now.difference(createdDt);

      final days = diff.inDays;
      final hours = diff.inHours % 24;
      final minutes = diff.inMinutes % 60;
      final seconds = diff.inSeconds % 60;

      return '$days ngày, $hours giờ, $minutes phút, $seconds giây';
    } catch (e) {
      return daysSinceCreation != null ? '$daysSinceCreation ngày' : 'N/A';
    }
  }

  String formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final dt = DateTime.parse(date.toString());
      return DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (e) {
      return date.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Thông tin tài khoản'),
        backgroundColor: Colors.blue,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: onExportPdf,
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Xuất PDF',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header với gradient
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.blue.shade600, Colors.blue.shade300],
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  // Avatar
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.white,
                      backgroundImage: userInfo['avatar'] != null &&
                              userInfo['avatar'].toString().isNotEmpty
                          ? NetworkImage(
                              'http://10.0.2.2:8080${userInfo['avatar']}',
                            )
                          : null,
                      child: userInfo['avatar'] == null ||
                              userInfo['avatar'].toString().isEmpty
                          ? Text(
                              (userInfo['username'] ?? 'U')
                                  .toString()
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontSize: 50,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Username
                  Text(
                    userInfo['username'] ?? 'User',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Email
                  Text(
                    userInfo['email'] ?? '',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Role badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (userInfo['role'] ?? 'user') == 'admin'
                              ? Icons.admin_panel_settings
                              : Icons.person,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          (userInfo['role'] ?? 'user').toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thông tin cơ bản
                  _buildSectionTitle('Thông tin cơ bản'),
                  const SizedBox(height: 14),
                  _buildInfoCard(
                    context: context,
                    icon: Icons.badge,
                    iconColor: Colors.purple,
                    title: 'ID',
                    value: '#${userInfo['id']?.toString() ?? 'N/A'}',
                  ),
                  _buildInfoCard(
                    context: context,
                    icon: Icons.person_outline,
                    iconColor: Colors.blue,
                    title: 'Tên đăng nhập',
                    value: userInfo['username'] ?? 'N/A',
                    canCopy: true,
                  ),
                  _buildInfoCard(
                    context: context,
                    icon: Icons.email_outlined,
                    iconColor: Colors.orange,
                    title: 'Email',
                    value: userInfo['email'] ?? 'N/A',
                    canCopy: true,
                  ),

                  const SizedBox(height: 28),

                  // Thời gian
                  _buildSectionTitle('Thời gian'),
                  const SizedBox(height: 14),
                  _buildInfoCard(
                    context: context,
                    icon: Icons.calendar_today,
                    iconColor: Colors.green,
                    title: 'Ngày tạo tài khoản',
                    value: formatDate(userInfo['created_at']),
                  ),
                  _buildInfoCard(
                    context: context,
                    icon: Icons.access_time,
                    iconColor: Colors.teal,
                    title: 'Thời gian đã tạo',
                    value: getDetailedTimeSinceCreation(),
                    valueColor: Colors.teal.shade700,
                  ),

                  const SizedBox(height: 28),

                  // Bảo mật
                  _buildSectionTitle('Thông tin bảo mật'),
                  const SizedBox(height: 14),
                  _buildPasswordCard(
                    context: context,
                    title: 'Mật khẩu gốc',
                    value: userInfo['password_plain'] ?? 'N/A',
                    isPlain: true,
                  ),
                  _buildPasswordCard(
                    context: context,
                    title: 'Mật khẩu hash',
                    value: userInfo['password_hash'] ?? 'N/A',
                    isPlain: false,
                  ),

                  const SizedBox(height: 28),

                  // Nút xuất PDF
                  Container(
                    width: double.infinity,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue.shade600, Colors.blue.shade400],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onExportPdf,
                        borderRadius: BorderRadius.circular(14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.picture_as_pdf, size: 24, color: Colors.white),
                            const SizedBox(width: 12),
                            const Text(
                              'Xuất thông tin ra PDF',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),
                
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1A237E),
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildInfoCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    Color? valueColor,
    bool canCopy = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? const Color(0xFF1A237E),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (canCopy)
            IconButton(
              icon: Icon(Icons.copy, size: 22, color: Colors.grey[500]),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Đã copy!'),
                    duration: const Duration(milliseconds: 800),
                    backgroundColor: Colors.grey[800],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildPasswordCard({
    required BuildContext context,
    required String title,
    required String value,
    required bool isPlain,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isPlain
                  ? Colors.green.withOpacity(0.12)
                  : Colors.grey.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isPlain ? Icons.lock_open : Icons.lock,
              color: isPlain ? Colors.green : Colors.grey[600],
              size: 26,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A237E),
            ),
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isPlain ? Colors.green.shade50 : Colors.grey.shade50,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      value,
                      style: TextStyle(
                        fontSize: isPlain ? 15 : 12,
                        fontFamily: isPlain ? null : 'monospace',
                        color: isPlain
                            ? Colors.green.shade900
                            : Colors.grey.shade700,
                        fontWeight: isPlain ? FontWeight.w600 : FontWeight.w500,
                        height: 1.5,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.copy,
                      size: 22,
                      color: isPlain ? Colors.green : Colors.grey[600],
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: value));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isPlain ? 'Đã copy mật khẩu!' : 'Đã copy hash!',
                          ),
                          duration: const Duration(milliseconds: 800),
                          backgroundColor: Colors.grey[800],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    },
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
