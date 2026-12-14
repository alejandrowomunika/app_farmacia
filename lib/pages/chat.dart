import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/api_config.dart';
import '../widgets/auto_text.dart';
import '../widgets/header.dart';
import '../widgets/footer.dart';
import '../theme/app_theme.dart';
import '../pages/scanner_page.dart';

class Chat extends StatefulWidget {
  const Chat({super.key});

  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  int selectedIndex = 2;

  static const String _phoneNumber = '+34616335693';
  static const String _whatsappPhone = '34616335693';

  static const List<Map<String, String>> _quickTopics = [
    {
      'title': 'Disponibilidad de producto',
      'subtitle': 'Pregunta si tenemos stock o cuándo llega',
      'message':
          'Hola, me gustaría consultar la disponibilidad de un producto de la farmacia.',
    },
    {
      'title': 'Consejo farmacéutico',
      'subtitle': 'Dudas sobre uso, dosis o cuidados',
      'message':
          'Hola, necesito consejo farmacéutico sobre un producto o tratamiento.',
    },
    {
      'title': 'Estado de mi pedido',
      'subtitle': 'Consulta el envío o recogida de tu compra',
      'message':
          'Hola, quería consultar el estado de un pedido realizado en la farmacia.',
    },
    {
      'title': 'Dermocosmética y piel',
      'subtitle': 'Recomendaciones personalizadas',
      'message':
          'Hola, me gustaría recibir una recomendación de dermocosmética.',
    },
  ];

  void onFooterTap(int index) {
    if (index == selectedIndex) return;
    setState(() => selectedIndex = index);

    if (index == 0) Navigator.pushReplacementNamed(context, '/');
    if (index == 1) Navigator.pushReplacementNamed(context, '/tienda');
    if (index == 3) Navigator.pushReplacementNamed(context, '/carrito');
  }

  void _openScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScannerPage()),
    );
  }

  Future<void> _openWhatsApp([String? customMessage]) async {
    final text = Uri.encodeComponent(
      customMessage ?? 'Hola, me gustaría hacer una consulta a la farmacia.',
    );
    final uri = Uri.parse('https://wa.me/$_whatsappPhone?text=$text');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      _showError('No se pudo abrir WhatsApp');
    }
  }

  Future<void> _callPharmacy() async {
    final uri = Uri(scheme: 'tel', path: _phoneNumber);
    final launched = await launchUrl(uri);
    if (!launched && mounted) {
      _showError('No se pudo abrir la aplicación de teléfono');
    }
  }

  Future<void> _sendEmail() async {
    final subject = Uri.encodeComponent('Consulta farmacéutica desde la App');
    final uri = Uri(
      scheme: 'mailto',
      path: ApiConfig.contactEmail,
      query: 'subject=$subject',
    );
    final launched = await launchUrl(uri);
    if (!launched && mounted) {
      _showError('No se pudo abrir la aplicación de correo');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: AutoText(
          message,
          style: AppText.body.copyWith(color: AppColors.white),
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroCard(),
                    const SizedBox(height: 18),
                    _buildQuickChannels(),
                    const SizedBox(height: 22),
                    _buildTopicsSection(),
                    const SizedBox(height: 22),
                    _buildScheduleCard(),
                    const SizedBox(height: 16),
                    _buildContactFormLink(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppFooter(
        currentIndex: selectedIndex,
        onTap: onFooterTap,
        onScanTap: _openScanner,
      ),
    );
  }

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.green700, AppColors.green500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.green500.withOpacity(0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AutoText(
                      'Atención Farmacéutica',
                      style: AppText.title.copyWith(
                        color: AppColors.white,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AutoText(
                      'Farmacia Guerrero Zieza · Cádiz',
                      style: AppText.small.copyWith(
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AutoText(
            'Resuelve tus dudas directamente con nuestro equipo farmacéutico por WhatsApp, teléfono o correo electrónico.',
            style: AppText.body.copyWith(
              color: Colors.white.withOpacity(0.95),
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => _openWhatsApp(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.green700,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.chat_rounded, size: 20),
              label: AutoText(
                'Escribir por WhatsApp',
                style: AppText.button.copyWith(
                  color: AppColors.green700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChannels() {
    return Row(
      children: [
        Expanded(
          child: _buildChannelCard(
            icon: Icons.phone_rounded,
            title: 'Llamar',
            subtitle: '616 335 693',
            color: AppColors.green600,
            bgColor: AppColors.green50,
            onTap: _callPharmacy,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildChannelCard(
            icon: Icons.email_rounded,
            title: 'Email',
            subtitle: 'Enviar correo',
            color: AppColors.purple600,
            bgColor: AppColors.purple50,
            onTap: _sendEmail,
          ),
        ),
      ],
    );
  }

  Widget _buildChannelCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AutoText(
                    title,
                    style: AppText.body.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AutoText(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.small.copyWith(
                      color: AppColors.textDark.withOpacity(0.55),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopicsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                color: AppColors.purple600,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            AutoText(
              'Consultas frecuentes',
              style: AppText.subtitle.copyWith(fontSize: 17),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._quickTopics.map((topic) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => _openWhatsApp(topic['message']),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.green50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppColors.green600,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AutoText(
                              topic['title']!,
                              style: AppText.body.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            AutoText(
                              topic['subtitle']!,
                              style: AppText.small.copyWith(
                                color: AppColors.textDark.withOpacity(0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: Colors.grey.shade400,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildScheduleCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.purple50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  color: AppColors.purple600,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              AutoText(
                'Horario de atención',
                style: AppText.subtitle.copyWith(fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildScheduleRow('Lunes - Viernes', '09:00 - 21:30', true),
          _buildScheduleRow('Sábados', '09:30 - 14:00', true),
          _buildScheduleRow('Domingos y festivos', 'Cerrado', false),
        ],
      ),
    );
  }

  Widget _buildScheduleRow(String day, String hours, bool isOpen) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AutoText(day, style: AppText.body.copyWith(fontSize: 13)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isOpen ? AppColors.green50 : Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: AutoText(
              hours,
              style: AppText.small.copyWith(
                color: isOpen ? AppColors.green700 : Colors.red.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactFormLink() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.pushNamed(context, '/contacto'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.purple600,
          side: const BorderSide(color: AppColors.purple200, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: AppColors.white,
        ),
        icon: const Icon(Icons.location_on_outlined, size: 20),
        label: AutoText(
          'Ver ubicación y formulario de contacto',
          style: AppText.body.copyWith(
            color: AppColors.purple600,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
