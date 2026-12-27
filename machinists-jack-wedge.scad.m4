// Pushed into the handle slot of the first machinist's jack bin, before it
// tilted the handle, to raise the handle's right end 10 degrees.
$fn = 50;

inch = 25.4;

handle_diameter = 0.155*inch;
handle_length = 2.948*inch;
handle_angle = 10;

slot_width = handle_diameter + 0.6;
slot_depth = 1.5*slot_width;  // round-bottomed, below the bin's top

stem_width = slot_width - 0.35;
cradle_width = 7;
groove_diameter = handle_diameter + 0.5;
free_end = 12;                 // of the handle, to pinch
thin_end = 1.5;                // height where the wedge starts

rise = tan(handle_angle);
function axis_z(x) = handle_diameter/2 + x*rise;  // handle rests on the slot floor at x=0

start = (thin_end + groove_diameter/2 - handle_diameter/2)/rise;
end = handle_length - free_end;
cradle_start = (slot_depth + groove_diameter/2 + 1 - handle_diameter/2)/rise;

module side_profile(from, bottom) {
    rotate([90, 0, 0])
    linear_extrude(height=20, center=true)
    polygon([[from, bottom], [end, bottom], [end, axis_z(end)], [from, axis_z(from)]]);
}

module along_slot() {
    rotate([90, 0, 90])
    linear_extrude(height=handle_length)
    children();
}

module stem() {
    intersection() {
        side_profile(start, 0);
        along_slot() hull() {
            translate([-stem_width/2 + 1, 0]) square([stem_width - 2, 0.01]);
            translate([-stem_width/2, 1]) square([stem_width, 30]);
        }
    }
}

module cradle() {
    intersection() {
        side_profile(cradle_start, slot_depth - (cradle_width - stem_width)/2);
        along_slot() hull() {
            translate([-stem_width/2, slot_depth - (cradle_width - stem_width)/2]) square([stem_width, 0.01]);
            translate([-cradle_width/2, slot_depth]) square([cradle_width, 30]);
        }
    }
}

module wedge() {
    difference() {
        union() {
            stem();
            cradle();
        }
        translate([0, 0, handle_diameter/2])
        rotate([0, 90 - handle_angle, 0])
            cylinder(d=groove_diameter, h=2*handle_length);
    }
}

wedge();
