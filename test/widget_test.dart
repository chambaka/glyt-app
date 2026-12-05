import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golyt/theme.dart';

void main() {
  test('GoLyt brand colours match the logo', () {
    expect(GoLyt.navy, const Color(0xFF002050));
    expect(GoLyt.cyan, const Color(0xFF00A8E8));
    expect(GoLyt.background, const Color(0xFFF5FAFC));
    expect(GoLyt.white, const Color(0xFFFFFFFF));
  });
}
