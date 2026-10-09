import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';

/// Holds the three text controllers for transport details.
class TransportControllers {
  final vehicle = TextEditingController();
  final driver = TextEditingController();
  final contact = TextEditingController();

  TransportControllers([TransportDetails? initial]) {
    if (initial != null) {
      vehicle.text = initial.vehicleNo;
      driver.text = initial.driverName;
      contact.text = initial.driverContact;
    }
  }

  TransportDetails get value => TransportDetails(vehicleNo: vehicle.text, driverName: driver.text, driverContact: contact.text);

  /// Null when fine, otherwise a message for the user.
  String? validate() {
    final c = contact.text.trim();
    if (c.isNotEmpty && !RegExp(r'^[0-9+\-\s()]{5,30}$').hasMatch(c)) return 'Enter a valid driver contact number.';
    return null;
  }

  void dispose() {
    vehicle.dispose();
    driver.dispose();
    contact.dispose();
  }
}

/// Optional vehicle no. / driver name / driver contact, shown as a collapsible card.
class TransportFields extends StatelessWidget {
  final TransportControllers controllers;
  final bool initiallyExpanded;
  const TransportFields({super.key, required this.controllers, this.initiallyExpanded = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: const Icon(Icons.local_shipping_outlined),
        title: const Text('Transport Details'),
        subtitle: const Text('Optional — vehicle, driver, contact', style: TextStyle(fontSize: 12)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          TextField(
            controller: controllers.vehicle,
            textCapitalization: TextCapitalization.characters,
            maxLength: 30,
            decoration: const InputDecoration(labelText: 'Vehicle No.', hintText: 'e.g. TKN-1234', counterText: '', prefixIcon: Icon(Icons.directions_car)),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controllers.driver,
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Driver Name', counterText: '', prefixIcon: Icon(Icons.person_outline)),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controllers.contact,
            keyboardType: TextInputType.phone,
            maxLength: 30,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s()]'))],
            decoration: const InputDecoration(labelText: 'Driver Contact No.', hintText: '03xx-xxxxxxx', counterText: '', prefixIcon: Icon(Icons.phone_outlined)),
          ),
        ],
      ),
    );
  }
}
