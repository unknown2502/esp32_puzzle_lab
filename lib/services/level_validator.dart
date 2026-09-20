bool validateLevel({
  required List<String> playerComponents,
  required List<String> playerBlocks,
  required List<String> requiredComponents,
  required List<String> requiredBlocks,
}) {
  if (playerComponents.length !=
      requiredComponents.length) {
    return false;
  }

  if (playerBlocks.length !=
      requiredBlocks.length) {
    return false;
  }

  for (int i = 0; i < requiredComponents.length; i++) {
    if (!playerComponents.contains(
      requiredComponents[i],
    )) {
      return false;
    }
  }

  for (int i = 0; i < requiredBlocks.length; i++) {
    if (playerBlocks[i] !=
        requiredBlocks[i]) {
      return false;
    }
  }

  return true;
}