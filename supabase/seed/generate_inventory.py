#!/usr/bin/env python3
"""Generates seed_inventory.sql: categories + fictional demo listings for IRX.

All stock, prices and supplier details are fictional demonstration data.
Manufacturer names describe what a part is; they do not imply that any
manufacturer verified, supplied or endorsed a listing.

Run:  python3 supabase/seed/generate_inventory.py > supabase/seed/seed_inventory.sql
"""
import json

SUPPLIER = "Recanvis Industrials Vallès, S.L."

# Pickup sites of the fictional supplier with road distance from Pl. Catalunya.
SITES = {
    "SBD": ("Sabadell", "Polígon Can Roqueta, Carrer de la Indústria 14", 24.0),
    "GRN": ("Granollers", "Polígon Congost, Av. Sant Julià 88", 30.5),
    "CRN": ("Cornellà de Llobregat", "Polígon Almeda, Carrer Gelada 6", 12.0),
    "MRT": ("Martorell", "Polígon Can Bayona, Carrer Llobregat 3", 33.0),
}

CATEGORIES = [
    ("bearings", "Bearings", "bearing"),
    ("belts-pulleys", "Belts & pulleys", "belt"),
    ("electric-motors", "Electric motors", "motor"),
    ("pumps", "Pumps", "pump"),
    ("valves", "Valves", "valve"),
    ("hydraulics", "Hydraulic components", "hydraulic"),
    ("pneumatics", "Pneumatic components", "cylinder"),
    ("sensors", "Sensors", "sensor"),
    ("electrical", "Electrical components", "electrical"),
    ("fasteners", "Fasteners", "fastener"),
    ("mechanical", "Mechanical components", "gear"),
]

# (category, illustration, name, brand, reference, specs, condition, qty, price, site, description)
P = [
    # Bearings — includes the HW2 prototype references
    ("bearings", "bearing", "Deep groove ball bearing", "SKF", "6205-2RS", {"Bore": "25 mm", "Outer diameter": "52 mm", "Width": "15 mm", "Seal": "Double rubber seal (2RS)", "Dynamic load rating": "14.8 kN"}, "new", 8, 12.50, "CRN", "Sealed single-row bearing in original packaging from an over-ordered maintenance kit. Suffix 2RS: contact seals on both sides."),
    ("bearings", "bearing", "Deep groove ball bearing", "FAG", "6205-2Z", {"Bore": "25 mm", "Outer diameter": "52 mm", "Width": "15 mm", "Seal": "Double metal shield (2Z)", "Dynamic load rating": "14.8 kN"}, "new", 12, 8.40, "SBD", "Shielded version. Not the same as 2RS: metal shields, not contact seals."),
    ("bearings", "bearing", "Deep groove ball bearing", "NSK", "6204DDU", {"Bore": "20 mm", "Outer diameter": "47 mm", "Width": "14 mm", "Seal": "Double contact seal (DDU)"}, "unused_surplus", 20, 7.20, "SBD", "Surplus from a discontinued conveyor line. Boxes opened for inventory count only."),
    ("bearings", "bearing", "Deep groove ball bearing", "SKF", "6306-2RS1/C3", {"Bore": "30 mm", "Outer diameter": "72 mm", "Width": "19 mm", "Clearance": "C3", "Seal": "2RS1"}, "new", 6, 21.90, "GRN", "C3 internal clearance for motor applications."),
    ("bearings", "bearing", "Self-aligning ball bearing", "SKF", "1208 EKTN9", {"Bore": "40 mm (tapered 1:12)", "Outer diameter": "80 mm", "Width": "18 mm", "Cage": "Polyamide"}, "new", 4, 46.00, "SBD", "Tapered bore for adapter sleeve mounting."),
    ("bearings", "bearing", "Spherical roller bearing", "Timken", "22212EJW33C3", {"Bore": "60 mm", "Outer diameter": "110 mm", "Width": "28 mm", "Clearance": "C3"}, "unused_surplus", 3, 118.00, "MRT", "Spare held for a crusher that was decommissioned in 2025."),
    ("bearings", "bearing", "Tapered roller bearing", "Timken", "30207", {"Bore": "35 mm", "Outer diameter": "72 mm", "Width": "18.25 mm"}, "new", 10, 18.60, "CRN", "Cone and cup supplied as a set."),
    ("bearings", "bearing", "Pillow block bearing unit", "NTN", "UCP208", {"Shaft": "40 mm", "Housing": "Cast iron pillow block", "Centre height": "49.2 mm", "Fixing": "Set screws"}, "used", 5, 24.00, "GRN", "Removed in working order during a line upgrade. Light surface marks on housing."),
    ("bearings", "bearing", "Angular contact ball bearing", "SKF", "7208 BECBP", {"Bore": "40 mm", "Outer diameter": "80 mm", "Width": "18 mm", "Contact angle": "40°"}, "new", 4, 52.30, "SBD", "Universally matchable single bearing."),
    ("bearings", "bearing", "Needle roller bearing", "INA", "NK25/20", {"Bore": "25 mm (shaft raceway)", "Outer diameter": "33 mm", "Width": "20 mm"}, "new", 16, 9.80, "CRN", "Without inner ring."),

    # Belts and pulleys
    ("belts-pulleys", "belt", "Timing belt", "Gates", "HTD 5M-450", {"Pitch": "5 mm", "Length": "450 mm", "Width": "15 mm", "Teeth": "90"}, "new", 5, 18.40, "CRN", "HTD profile timing belt, sealed in original sleeve."),
    ("belts-pulleys", "belt", "Timing belt", "Gates", "HTD 5M-450-15", {"Pitch": "5 mm", "Length": "450 mm", "Width": "15 mm", "Teeth": "90"}, "unused_surplus", 7, 14.70, "MRT", "Same profile and length as HTD 5M-450, listed with explicit width suffix."),
    ("belts-pulleys", "belt", "Timing belt", "Optibelt", "HTD 8M-1200-30", {"Pitch": "8 mm", "Length": "1200 mm", "Width": "30 mm", "Teeth": "150"}, "new", 3, 64.00, "SBD", "Heavy-duty timing belt for packaging drives."),
    ("belts-pulleys", "belt", "Classical V-belt", "Continental", "SPA 1250", {"Profile": "SPA", "Datum length": "1250 mm", "Top width": "12.7 mm"}, "new", 12, 11.20, "GRN", "Wrapped narrow V-belt."),
    ("belts-pulleys", "belt", "Classical V-belt", "Gates", "A42", {"Profile": "A (13 × 8 mm)", "Inside length": "42 in (1067 mm)"}, "new", 15, 6.90, "CRN", "Matched set available on request."),
    ("belts-pulleys", "belt", "Poly-V ribbed belt", "Hutchinson", "8PJ1016", {"Profile": "PJ", "Ribs": "8", "Effective length": "1016 mm"}, "new", 6, 13.50, "SBD", "Ribbed belt for compact high-speed drives."),
    ("belts-pulleys", "pulley", "Taper-lock V-belt pulley", "Fenner", "SPA 160-2 2012", {"Profile": "SPA", "Grooves": "2", "Pitch diameter": "160 mm", "Bush": "2012"}, "new", 4, 38.00, "GRN", "Cast iron pulley; taper bush not included."),
    ("belts-pulleys", "pulley", "Timing pulley", "Gates", "P32-5M-15", {"Pitch": "5 mm HTD", "Teeth": "32", "Belt width": "15 mm", "Bore": "Pilot 8 mm"}, "new", 6, 22.40, "CRN", "Aluminium pulley with flanges, pilot bore for reboring."),
    ("belts-pulleys", "pulley", "Taper-lock bush", "Fenner", "2012 × 30 mm", {"Bush size": "2012", "Bore": "30 mm", "Keyway": "8 mm"}, "new", 10, 9.60, "GRN", "Cast iron bush with keyway."),

    # Electric motors
    ("electric-motors", "motor", "Three-phase induction motor", "Siemens", "1LE1001-0EB42-2AA4", {"Power": "1.1 kW", "Poles": "4 (1450 rpm)", "Frame": "IEC 90S", "Mounting": "B3", "Efficiency": "IE3", "Voltage": "230/400 V 50 Hz"}, "new", 2, 289.00, "SBD", "Ordered for a project that changed scope. Crate unopened."),
    ("electric-motors", "motor", "Three-phase induction motor", "ABB", "3GAA102001-ADE", {"Power": "2.2 kW", "Poles": "4", "Frame": "IEC 100L", "Mounting": "B3", "Efficiency": "IE3"}, "unused_surplus", 1, 345.00, "MRT", "Stored indoors since 2024. Insulation resistance can be measured at pickup."),
    ("electric-motors", "motor", "Three-phase induction motor", "WEG", "W22 0.75kW 4P 80", {"Power": "0.75 kW", "Poles": "4", "Frame": "IEC 80", "Mounting": "B14", "Efficiency": "IE3"}, "new", 3, 176.00, "GRN", "Flange-mounted B14 small face."),
    ("electric-motors", "motor", "Geared motor", "SEW-Eurodrive", "R27 DRN80M4", {"Power": "0.75 kW", "Output speed": "52 rpm", "Ratio": "26.97", "Mounting": "M1 foot"}, "used", 1, 410.00, "SBD", "Removed from a palletiser after a layout change. Ran approx. 6,000 h."),
    ("electric-motors", "motor", "Brake motor", "Lenze", "MDEBA1M100-32", {"Power": "3 kW", "Brake": "24 V DC spring-applied", "Frame": "IEC 100"}, "refurbished", 1, 520.00, "MRT", "Rewound and new bearings fitted by a workshop in 2026; test sheet included."),

    # Pumps
    ("pumps", "pump", "Centrifugal pump", "Grundfos", "CR 5-8 A-FGJ-A-E-HQQE", {"Flow": "5 m³/h nominal", "Stages": "8", "Motor": "1.1 kW", "Seal": "HQQE"}, "used", 1, 640.00, "GRN", "Vertical multistage pump removed from a water treatment skid; fully drained."),
    ("pumps", "pump", "End-suction centrifugal pump", "KSB", "Etanorm 040-025-160", {"Flow": "12 m³/h", "Head": "32 m", "Impeller": "160 mm", "Material": "Grey cast iron"}, "unused_surplus", 1, 780.00, "SBD", "Bare-shaft pump, never installed."),
    ("pumps", "pump", "Gear pump", "Bosch Rexroth", "AZPF-11-008RCB20MB", {"Displacement": "8 cm³/rev", "Max pressure": "250 bar", "Rotation": "Clockwise"}, "new", 2, 198.00, "MRT", "External gear pump for hydraulic power units."),
    ("pumps", "pump", "Diaphragm pump", "Graco", "Husky 515 D52911", {"Ports": "1/2 in", "Max flow": "57 l/min", "Body": "Polypropylene"}, "used", 1, 365.00, "CRN", "Air-operated double diaphragm pump, new diaphragms fitted."),
    ("pumps", "pump", "Mechanical seal", "EagleBurgmann", "MG1/28-G60", {"Shaft": "28 mm", "Faces": "Carbon / SiC", "Elastomer": "EPDM"}, "new", 4, 58.00, "SBD", "Elastomer bellows seal."),

    # Valves
    ("valves", "valve", "Ball valve", "Genebre", "2025 DN25", {"Size": "DN25 (1 in)", "Connection": "BSP female thread", "Body": "Stainless steel AISI 316", "Pressure": "PN63"}, "new", 9, 27.50, "CRN", "Three-piece ball valve with lever."),
    ("valves", "valve", "Butterfly valve", "Keystone", "F990 DN100", {"Size": "DN100", "Type": "Wafer", "Seat": "EPDM", "Operator": "Lever"}, "unused_surplus", 2, 96.00, "GRN", "Wafer pattern, suitable between PN10/16 flanges."),
    ("valves", "valve", "Solenoid valve", "ASCO", "SCG238A002", {"Size": "1/2 in", "Function": "2/2 NC", "Coil": "24 V DC", "Body": "Brass"}, "new", 5, 74.00, "SBD", "Normally closed general-service solenoid valve."),
    ("valves", "valve", "Check valve", "Genebre", "2440 DN40", {"Size": "DN40", "Type": "Spring disc", "Body": "Stainless steel"}, "new", 6, 31.00, "MRT", "Wafer disc check valve."),
    ("valves", "valve", "Pressure relief valve", "Danfoss", "SV 15 1/2in 6bar", {"Size": "1/2 in", "Set pressure": "6 bar", "Medium": "Water / air"}, "new", 4, 42.00, "CRN", "Factory-set relief valve with test lever."),
    ("valves", "valve", "Pneumatic actuated ball valve", "Bray", "S92-DN50", {"Size": "DN50", "Actuator": "Double acting", "Air supply": "5.5 bar"}, "used", 1, 210.00, "GRN", "Removed in working order from a CIP circuit."),

    # Hydraulics
    ("hydraulics", "hydraulic", "Hydraulic cylinder", "Parker", "CHD 40/22×200", {"Bore": "40 mm", "Rod": "22 mm", "Stroke": "200 mm", "Max pressure": "160 bar"}, "unused_surplus", 2, 185.00, "MRT", "ISO 6020/2 mounting, spare for a press."),
    ("hydraulics", "hydraulic", "Directional control valve", "Bosch Rexroth", "4WE6D6X/EG24N9K4", {"Size": "NG6", "Function": "4/2", "Coil": "24 V DC", "Max pressure": "350 bar"}, "new", 3, 165.00, "SBD", "CETOP 3 solenoid valve."),
    ("hydraulics", "hydraulic", "Hydraulic hose assembly", "Parker", "2SN DN10 × 1000", {"Inside diameter": "10 mm", "Length": "1000 mm", "Fittings": "DKOL M18×1.5", "Working pressure": "330 bar"}, "new", 8, 29.00, "CRN", "Two-wire braid hose with crimped fittings."),
    ("hydraulics", "hydraulic", "Return line filter element", "HYDAC", "0160 R 010 BN4HC", {"Filtration": "10 µm", "Media": "Betamicron"}, "new", 10, 36.00, "GRN", "Genuine-pattern element from an over-stocked order."),
    ("hydraulics", "hydraulic", "Pressure gauge", "WIKA", "213.53.063 0-250bar", {"Range": "0–250 bar", "Dial": "63 mm", "Connection": "G1/4 bottom", "Filling": "Glycerine"}, "new", 12, 14.00, "CRN", "Glycerine-filled gauge for hydraulic units."),

    # Pneumatics
    ("pneumatics", "cylinder", "ISO 15552 pneumatic cylinder", "Festo", "DSBC-50-100-PPVA-N3", {"Bore": "50 mm", "Stroke": "100 mm", "Cushioning": "Adjustable pneumatic"}, "new", 3, 112.00, "SBD", "Profile cylinder with position sensing slot."),
    ("pneumatics", "cylinder", "Compact cylinder", "SMC", "CQ2B32-25D", {"Bore": "32 mm", "Stroke": "25 mm", "Action": "Double acting"}, "unused_surplus", 6, 46.00, "GRN", "Compact cylinder from a cancelled fixture build."),
    ("pneumatics", "valve", "5/2 solenoid valve", "Festo", "VUVG-L14-M52-MT-G18-1P3", {"Function": "5/2 monostable", "Port": "G1/8", "Voltage": "24 V DC"}, "new", 8, 68.00, "SBD", "Sub-base mounting valve with manual override."),
    ("pneumatics", "cylinder", "Filter regulator", "SMC", "AW30-F03G", {"Port": "3/8 in", "Filtration": "5 µm", "Range": "0.05–0.85 MPa", "Gauge": "Included"}, "new", 5, 39.00, "CRN", "FRL unit with gauge."),
    ("pneumatics", "fastener", "Push-in fitting assortment", "Legris", "3175 08 13", {"Tube": "8 mm", "Thread": "G1/4", "Type": "Male stud, straight"}, "new", 120, 2.10, "GRN", "Bulk surplus, sold per unit."),
    ("pneumatics", "cylinder", "Rodless pneumatic cylinder", "Festo", "DGC-25-500-KF-PPV-A", {"Bore": "25 mm", "Stroke": "500 mm", "Guide": "Recirculating ball"}, "used", 1, 395.00, "MRT", "Removed from a pick-and-place unit; cleaned and tested."),

    # Sensors
    ("sensors", "sensor", "Inductive proximity sensor", "Sick", "IME18-08BPSZC0S", {"Housing": "M18", "Sensing range": "8 mm", "Output": "PNP NO", "Connection": "M12 4-pin"}, "new", 14, 24.00, "CRN", "Flush mount inductive sensor."),
    ("sensors", "sensor", "Photoelectric sensor", "Omron", "E3Z-R61", {"Type": "Retro-reflective", "Range": "4 m", "Output": "NPN", "Supply": "12–24 V DC"}, "new", 9, 48.00, "SBD", "Compact retro-reflective sensor, reflector not included."),
    ("sensors", "sensor", "Pressure transmitter", "IFM", "PN7094", {"Range": "−1 to 10 bar", "Output": "2 × PNP / IO-Link", "Process connection": "G1/4"}, "new", 4, 132.00, "GRN", "Pressure sensor with display."),
    ("sensors", "sensor", "PT100 temperature sensor", "JUMO", "902030/10-402", {"Element": "Pt100 class A", "Probe": "6 × 100 mm", "Range": "−50 to 400 °C"}, "new", 7, 41.00, "CRN", "Screw-in RTD with connection head."),
    ("sensors", "sensor", "Incremental rotary encoder", "Kübler", "8.5000.8352.1024", {"Resolution": "1024 PPR", "Shaft": "10 mm", "Output": "Push-pull"}, "unused_surplus", 2, 145.00, "MRT", "Spare encoder for a cut-to-length line."),
    ("sensors", "sensor", "Capacitive level sensor", "Pepperl+Fuchs", "CBN10-F46-E2", {"Range": "10 mm", "Housing": "40 × 40 mm", "Output": "PNP"}, "used", 3, 38.00, "SBD", "Removed during a hopper replacement."),

    # Electrical
    ("electrical", "electrical", "Contactor", "Schneider Electric", "LC1D18BD", {"Rated current": "18 A (AC-3)", "Coil": "24 V DC", "Poles": "3P + 1NO + 1NC"}, "new", 10, 39.00, "CRN", "TeSys D contactor."),
    ("electrical", "electrical", "Motor protection circuit breaker", "Siemens", "3RV2011-1HA10", {"Setting range": "5.5–8 A", "Frame": "S00"}, "new", 6, 58.00, "SBD", "Thermal-magnetic motor protector."),
    ("electrical", "electrical", "Variable frequency drive", "ABB", "ACS580-01-05A7-4", {"Power": "2.2 kW", "Supply": "3 × 400 V", "Rated current": "5.7 A", "Enclosure": "IP21"}, "unused_surplus", 1, 495.00, "GRN", "Boxed drive, firmware not updated."),
    ("electrical", "electrical", "Miniature circuit breaker", "Hager", "MCN316", {"Rating": "16 A", "Curve": "C", "Poles": "3", "Breaking capacity": "6 kA"}, "new", 18, 17.50, "CRN", "DIN rail MCB."),
    ("electrical", "electrical", "24 V DC power supply", "Phoenix Contact", "QUINT4-PS/1AC/24DC/10", {"Output": "24 V DC 10 A", "Input": "100–240 V AC"}, "new", 3, 189.00, "SBD", "DIN rail power supply with boost."),
    ("electrical", "electrical", "Safety relay", "Pilz", "PNOZ X2.8P 24VACDC", {"Contacts": "3 n/o, 1 n/c", "Supply": "24 V AC/DC"}, "used", 2, 96.00, "MRT", "Removed from a decommissioned guard circuit; function tested."),
    ("electrical", "electrical", "PLC digital input module", "Siemens", "6ES7521-1BH00-0AB0", {"Inputs": "16 DI, 24 V DC", "System": "S7-1500"}, "unused_surplus", 2, 210.00, "GRN", "Spare module, sealed."),

    # Fasteners
    ("fasteners", "fastener", "Hex head bolt", "Würth", "DIN 933 M12×40 8.8 zn", {"Thread": "M12 × 1.75", "Length": "40 mm", "Grade": "8.8", "Finish": "Zinc plated"}, "new", 400, 0.32, "CRN", "Box surplus sold per unit; minimum sensible order 25."),
    ("fasteners", "fastener", "Socket head cap screw", "Bossard", "ISO 4762 M8×30 12.9", {"Thread": "M8", "Length": "30 mm", "Grade": "12.9", "Finish": "Black oxide"}, "new", 300, 0.28, "SBD", "Sold per unit."),
    ("fasteners", "fastener", "Hex nut stainless", "Würth", "DIN 934 M16 A4", {"Thread": "M16", "Material": "A4-70 stainless"}, "new", 250, 0.45, "GRN", "Stainless nuts for wash-down areas."),
    ("fasteners", "fastener", "Chemical anchor stud", "Hilti", "HAS-U 5.8 M12×110", {"Thread": "M12", "Length": "110 mm", "Grade": "5.8"}, "unused_surplus", 60, 3.10, "MRT", "Surplus from a plant extension project."),

    # Mechanical
    ("mechanical", "gear", "Spur gear", "Mädler", "M2-Z32", {"Module": "2", "Teeth": "32", "Face width": "20 mm", "Material": "C45 steel"}, "used", 6, 26.50, "SBD", "Light wear, no chipped teeth."),
    ("mechanical", "chain", "Roller chain", "Renold", "08B-1 × 5 m", {"Pitch": "12.7 mm (1/2 in)", "Strand": "Simplex", "Length": "5 m"}, "new", 4, 44.00, "GRN", "ISO 606 roller chain with connecting link."),
    ("mechanical", "coupling", "Jaw coupling", "KTR", "ROTEX 28 98 Sh A", {"Size": "28", "Spider": "98 Shore A", "Max bore": "38 mm"}, "new", 5, 34.00, "CRN", "Hubs unbored; spider included."),
    ("mechanical", "shaft", "Linear shaft", "Bosch Rexroth", "R1000-025-00300", {"Diameter": "25 mm", "Length": "300 mm", "Material": "Hardened ground steel"}, "used", 4, 32.00, "SBD", "Ground shaft from a dismantled transfer unit."),
    ("mechanical", "bearing", "Linear guide block", "THK", "HSR20A1SS", {"Rail size": "20", "Type": "Flange block", "Preload": "Normal"}, "new", 4, 88.00, "GRN", "Block only, rail not included."),
    ("mechanical", "gear", "Worm gearbox", "Bonfiglioli", "VF 49 i=28", {"Ratio": "28:1", "Input": "IEC 71 B14", "Output": "Hollow shaft 25 mm"}, "refurbished", 2, 145.00, "MRT", "Overhauled with new seals and oil."),
    ("mechanical", "fastener", "Oil seal", "Simrit", "BA 40×62×8 NBR", {"Inner diameter": "40 mm", "Outer diameter": "62 mm", "Width": "8 mm", "Material": "NBR"}, "new", 30, 3.80, "CRN", "Radial shaft seal with spring."),
]

STATUS_OVERRIDES = {
    # A few drafts and one out-of-stock listing so supplier dashboards show real states.
    "8PJ1016": ("draft", None),
    "PNOZ X2.8P 24VACDC": ("draft", None),
    "HSR20A1SS": ("draft", None),
    "MG1/28-G60": ("published", 0),
}


def q(v):
    if v is None:
        return "null"
    return "'" + str(v).replace("'", "''") + "'"


def main():
    out = []
    out.append("-- IRX demo inventory · generated by generate_inventory.py · fictional data only")
    out.append("-- Run after demo accounts exist (the supplier must already be provisioned).")
    out.append("begin;")
    for i, (slug, name, icon) in enumerate(CATEGORIES):
        out.append(
            f"insert into public.categories (slug, name, icon, sort_order) values ({q(slug)}, {q(name)}, {q(icon)}, {i}) "
            "on conflict (slug) do update set name = excluded.name, icon = excluded.icon, sort_order = excluded.sort_order;"
        )
    out.append(
        "do $$ begin if not exists (select 1 from public.suppliers where business_name = "
        + q(SUPPLIER)
        + ") then raise exception 'Provision the demo supplier first'; end if; end $$;"
    )
    for idx, (cat, illus, name, brand, ref, specs, cond, qty, price, site, desc) in enumerate(P):
        city, addr, dist = SITES[site]
        status, qty_override = STATUS_OVERRIDES.get(ref, ("published", None))
        if qty_override is not None:
            qty = qty_override
        # Stagger creation times so "recently added" ordering is meaningful.
        created = f"now() - interval '{(len(P) - idx) * 9} hours'"
        out.append(
            "insert into public.parts (supplier_id, category_id, name, brand, reference, description, specs, condition, "
            "quantity_total, unit_price, pickup_city, pickup_address, distance_km, status, illustration, created_at, updated_at) "
            f"select s.id, c.id, {q(name)}, {q(brand)}, {q(ref)}, {q(desc + ' Fictional demonstration listing.')}, "
            f"{q(json.dumps(specs, ensure_ascii=False))}::jsonb, {q(cond)}, {qty}, {price:.2f}, {q(city)}, {q(addr)}, {dist}, "
            f"{q(status)}, {q(illus)}, {created}, {created} "
            f"from public.suppliers s, public.categories c where s.business_name = {q(SUPPLIER)} and c.slug = {q(cat)} "
            f"and not exists (select 1 from public.parts p where p.supplier_id = s.id and p.reference = {q(ref)});"
        )
    out.append("commit;")
    print("\n".join(out))
    import sys
    print(f"-- {len(P)} listings", file=sys.stderr)


if __name__ == "__main__":
    main()
