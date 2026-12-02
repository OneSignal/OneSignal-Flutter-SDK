enum InAppMessageType {
  topBanner('Top', 'top_banner', isPrimary: true),
  centerModal('Center', 'center_modal', isPrimary: true),
  bottomBanner('Bottom', 'bottom_banner', isPrimary: true),
  fullScreen('Full', 'full_screen', isPrimary: true),
  carousel('Carousel', 'carousel'),
  html('HTML', 'html'),
  fullBleed('Full Bleed', 'full_bleed'),
  carouselBleed('Carousel Bleed', 'carousel_bleed');

  final String label;
  final String triggerValue;
  final bool isPrimary;

  const InAppMessageType(
    this.label,
    this.triggerValue, {
    this.isPrimary = false,
  });
}
