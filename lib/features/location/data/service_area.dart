import 'package:latlong2/latlong.dart';

import '../../../shared/models/place.dart';

/// Client-side service area boundary for Ramanathapuram District.
///
/// Mirrors `customer-web/src/lib/serviceArea.js` (simplified OpenStreetMap
/// boundary for Ramanathapuram district, relation 1819773).
class ServiceArea {
  const ServiceArea._();

  /// Ramanathapuram center fallback used when GPS is unavailable or outside
  /// the district.
  static const LatLng ramanathapuramCenter = LatLng(9.3652354, 78.8343193);

  static const double southBound = 9.0874559;
  static const double northBound = 9.947231;
  static const double westBound = 78.2149108;
  static const double eastBound = 79.4611126;

  static const String outsideDistrictMessage =
      'Pickup must be within Ramanathapuram District. Choose a location inside the district.';

  static const List<List<LatLng>> ramanathapuramBoundaryRings = [
    [
      LatLng(9.434, 78.215), LatLng(9.425, 78.222), LatLng(9.411, 78.223), LatLng(9.407, 78.242), LatLng(9.392, 78.245), LatLng(9.382, 78.243),
      LatLng(9.375, 78.253), LatLng(9.377, 78.259), LatLng(9.387, 78.263), LatLng(9.384, 78.274), LatLng(9.390, 78.282), LatLng(9.390, 78.292),
      LatLng(9.388, 78.295), LatLng(9.383, 78.295), LatLng(9.386, 78.298), LatLng(9.384, 78.303), LatLng(9.375, 78.308), LatLng(9.369, 78.306),
      LatLng(9.369, 78.300), LatLng(9.366, 78.301), LatLng(9.366, 78.305), LatLng(9.365, 78.307), LatLng(9.350, 78.305), LatLng(9.345, 78.310),
      LatLng(9.343, 78.295), LatLng(9.331, 78.294), LatLng(9.325, 78.299), LatLng(9.325, 78.300), LatLng(9.325, 78.304), LatLng(9.328, 78.305),
      LatLng(9.328, 78.308), LatLng(9.335, 78.311), LatLng(9.334, 78.323), LatLng(9.346, 78.332), LatLng(9.354, 78.333), LatLng(9.353, 78.350),
      LatLng(9.358, 78.355), LatLng(9.349, 78.362), LatLng(9.336, 78.364), LatLng(9.327, 78.361), LatLng(9.320, 78.355), LatLng(9.310, 78.353),
      LatLng(9.308, 78.345), LatLng(9.297, 78.346), LatLng(9.282, 78.335), LatLng(9.276, 78.325), LatLng(9.284, 78.308), LatLng(9.281, 78.302),
      LatLng(9.285, 78.281), LatLng(9.258, 78.272), LatLng(9.202, 78.269), LatLng(9.205, 78.293), LatLng(9.200, 78.295), LatLng(9.177, 78.290),
      LatLng(9.142, 78.273), LatLng(9.135, 78.294), LatLng(9.132, 78.318), LatLng(9.129, 78.321), LatLng(9.118, 78.355), LatLng(9.100, 78.356),
      LatLng(9.103, 78.365), LatLng(9.100, 78.368), LatLng(9.097, 78.383), LatLng(9.094, 78.386), LatLng(9.111, 78.412), LatLng(9.126, 78.457),
      LatLng(9.127, 78.482), LatLng(9.135, 78.514), LatLng(9.137, 78.546), LatLng(9.135, 78.564), LatLng(9.131, 78.577), LatLng(9.143, 78.593),
      LatLng(9.149, 78.609), LatLng(9.158, 78.658), LatLng(9.159, 78.651), LatLng(9.167, 78.649), LatLng(9.171, 78.643), LatLng(9.177, 78.643),
      LatLng(9.193, 78.660), LatLng(9.196, 78.680), LatLng(9.190, 78.718), LatLng(9.201, 78.722), LatLng(9.203, 78.719), LatLng(9.209, 78.728),
      LatLng(9.216, 78.756), LatLng(9.229, 78.794), LatLng(9.236, 78.805), LatLng(9.238, 78.818), LatLng(9.254, 78.861), LatLng(9.257, 78.877),
      LatLng(9.250, 78.906), LatLng(9.266, 78.927), LatLng(9.274, 78.977), LatLng(9.270, 79.019), LatLng(9.261, 79.064), LatLng(9.260, 79.093),
      LatLng(9.277, 79.148), LatLng(9.282, 79.191), LatLng(9.285, 79.160), LatLng(9.292, 79.140), LatLng(9.287, 79.131), LatLng(9.289, 79.105),
      LatLng(9.301, 79.064), LatLng(9.317, 79.037), LatLng(9.355, 78.989), LatLng(9.407, 78.939), LatLng(9.454, 78.908), LatLng(9.480, 78.898),
      LatLng(9.492, 78.900), LatLng(9.494, 78.904), LatLng(9.491, 78.910), LatLng(9.494, 78.914), LatLng(9.512, 78.916), LatLng(9.530, 78.922),
      LatLng(9.542, 78.919), LatLng(9.595, 78.929), LatLng(9.609, 78.935), LatLng(9.630, 78.959), LatLng(9.653, 78.970), LatLng(9.668, 78.972),
      LatLng(9.689, 78.981), LatLng(9.710, 78.996), LatLng(9.732, 79.016), LatLng(9.762, 79.037), LatLng(9.773, 79.058), LatLng(9.792, 79.069),
      LatLng(9.801, 79.079), LatLng(9.814, 79.082), LatLng(9.829, 79.092), LatLng(9.837, 79.107), LatLng(9.847, 79.114), LatLng(9.855, 79.103),
      LatLng(9.854, 79.076), LatLng(9.850, 79.070), LatLng(9.859, 79.060), LatLng(9.860, 79.045), LatLng(9.865, 79.040), LatLng(9.869, 79.038),
      LatLng(9.883, 79.035), LatLng(9.894, 79.025), LatLng(9.903, 79.023), LatLng(9.902, 79.015), LatLng(9.947, 78.990), LatLng(9.946, 78.988),
      LatLng(9.944, 78.988), LatLng(9.942, 78.977), LatLng(9.944, 78.965), LatLng(9.924, 78.962), LatLng(9.918, 78.944), LatLng(9.922, 78.937),
      LatLng(9.935, 78.935), LatLng(9.927, 78.928), LatLng(9.929, 78.913), LatLng(9.936, 78.905), LatLng(9.933, 78.897), LatLng(9.929, 78.893),
      LatLng(9.919, 78.892), LatLng(9.920, 78.897), LatLng(9.917, 78.900), LatLng(9.914, 78.894), LatLng(9.913, 78.893), LatLng(9.909, 78.892),
      LatLng(9.894, 78.900), LatLng(9.884, 78.892), LatLng(9.881, 78.892), LatLng(9.880, 78.892), LatLng(9.881, 78.883), LatLng(9.887, 78.877),
      LatLng(9.883, 78.873), LatLng(9.876, 78.872), LatLng(9.875, 78.880), LatLng(9.861, 78.872), LatLng(9.857, 78.873), LatLng(9.855, 78.869),
      LatLng(9.848, 78.869), LatLng(9.845, 78.872), LatLng(9.836, 78.866), LatLng(9.824, 78.873), LatLng(9.811, 78.864), LatLng(9.804, 78.871),
      LatLng(9.798, 78.865), LatLng(9.790, 78.866), LatLng(9.786, 78.871), LatLng(9.787, 78.888), LatLng(9.765, 78.894), LatLng(9.747, 78.882),
      LatLng(9.755, 78.874), LatLng(9.755, 78.869), LatLng(9.761, 78.867), LatLng(9.766, 78.855), LatLng(9.762, 78.851), LatLng(9.755, 78.854),
      LatLng(9.745, 78.847), LatLng(9.750, 78.834), LatLng(9.750, 78.822), LatLng(9.744, 78.817), LatLng(9.732, 78.826), LatLng(9.732, 78.818),
      LatLng(9.732, 78.815), LatLng(9.740, 78.814), LatLng(9.740, 78.807), LatLng(9.760, 78.804), LatLng(9.763, 78.813), LatLng(9.762, 78.821),
      LatLng(9.771, 78.826), LatLng(9.776, 78.820), LatLng(9.778, 78.828), LatLng(9.781, 78.831), LatLng(9.780, 78.841), LatLng(9.791, 78.849),
      LatLng(9.796, 78.849), LatLng(9.800, 78.842), LatLng(9.794, 78.834), LatLng(9.799, 78.824), LatLng(9.804, 78.821), LatLng(9.804, 78.808),
      LatLng(9.816, 78.807), LatLng(9.823, 78.802), LatLng(9.824, 78.808), LatLng(9.816, 78.814), LatLng(9.816, 78.823), LatLng(9.824, 78.827),
      LatLng(9.828, 78.823), LatLng(9.834, 78.830), LatLng(9.852, 78.822), LatLng(9.845, 78.809), LatLng(9.835, 78.805), LatLng(9.836, 78.804),
      LatLng(9.838, 78.803), LatLng(9.850, 78.803), LatLng(9.854, 78.808), LatLng(9.867, 78.802), LatLng(9.869, 78.814), LatLng(9.879, 78.817),
      LatLng(9.886, 78.810), LatLng(9.890, 78.795), LatLng(9.881, 78.785), LatLng(9.875, 78.784), LatLng(9.874, 78.772), LatLng(9.876, 78.763),
      LatLng(9.882, 78.761), LatLng(9.884, 78.757), LatLng(9.885, 78.754), LatLng(9.876, 78.750), LatLng(9.874, 78.746), LatLng(9.871, 78.754),
      LatLng(9.876, 78.758), LatLng(9.857, 78.756), LatLng(9.852, 78.748), LatLng(9.852, 78.747), LatLng(9.852, 78.746), LatLng(9.862, 78.746),
      LatLng(9.864, 78.739), LatLng(9.871, 78.737), LatLng(9.871, 78.725), LatLng(9.861, 78.720), LatLng(9.861, 78.712), LatLng(9.857, 78.717),
      LatLng(9.850, 78.718), LatLng(9.837, 78.710), LatLng(9.832, 78.718), LatLng(9.843, 78.721), LatLng(9.841, 78.724), LatLng(9.830, 78.727),
      LatLng(9.818, 78.718), LatLng(9.812, 78.707), LatLng(9.803, 78.707), LatLng(9.798, 78.712), LatLng(9.799, 78.722), LatLng(9.796, 78.727),
      LatLng(9.790, 78.726), LatLng(9.786, 78.731), LatLng(9.777, 78.730), LatLng(9.767, 78.735), LatLng(9.767, 78.728), LatLng(9.763, 78.727),
      LatLng(9.765, 78.721), LatLng(9.755, 78.727), LatLng(9.752, 78.727), LatLng(9.751, 78.726), LatLng(9.750, 78.702), LatLng(9.743, 78.708),
      LatLng(9.737, 78.708), LatLng(9.734, 78.719), LatLng(9.727, 78.719), LatLng(9.725, 78.725), LatLng(9.716, 78.722), LatLng(9.711, 78.726),
      LatLng(9.709, 78.738), LatLng(9.711, 78.744), LatLng(9.708, 78.747), LatLng(9.718, 78.754), LatLng(9.720, 78.778), LatLng(9.712, 78.783),
      LatLng(9.705, 78.795), LatLng(9.699, 78.795), LatLng(9.696, 78.799), LatLng(9.685, 78.794), LatLng(9.676, 78.794), LatLng(9.675, 78.793),
      LatLng(9.674, 78.791), LatLng(9.672, 78.795), LatLng(9.668, 78.795), LatLng(9.663, 78.789), LatLng(9.654, 78.786), LatLng(9.644, 78.795),
      LatLng(9.639, 78.795), LatLng(9.636, 78.787), LatLng(9.633, 78.794), LatLng(9.626, 78.796), LatLng(9.622, 78.802), LatLng(9.626, 78.808),
      LatLng(9.625, 78.817), LatLng(9.619, 78.826), LatLng(9.601, 78.821), LatLng(9.599, 78.800), LatLng(9.595, 78.788), LatLng(9.596, 78.782),
      LatLng(9.593, 78.782), LatLng(9.589, 78.774), LatLng(9.593, 78.754), LatLng(9.586, 78.747), LatLng(9.590, 78.744), LatLng(9.594, 78.701),
      LatLng(9.606, 78.685), LatLng(9.595, 78.679), LatLng(9.578, 78.694), LatLng(9.560, 78.680), LatLng(9.545, 78.654), LatLng(9.538, 78.656),
      LatLng(9.535, 78.662), LatLng(9.528, 78.658), LatLng(9.520, 78.658), LatLng(9.520, 78.655), LatLng(9.537, 78.617), LatLng(9.543, 78.615),
      LatLng(9.559, 78.616), LatLng(9.559, 78.602), LatLng(9.566, 78.591), LatLng(9.570, 78.589), LatLng(9.572, 78.588), LatLng(9.576, 78.576),
      LatLng(9.568, 78.571), LatLng(9.573, 78.562), LatLng(9.577, 78.529), LatLng(9.583, 78.516), LatLng(9.596, 78.503), LatLng(9.599, 78.496),
      LatLng(9.601, 78.495), LatLng(9.602, 78.497), LatLng(9.604, 78.499), LatLng(9.611, 78.502), LatLng(9.613, 78.479), LatLng(9.629, 78.472),
      LatLng(9.637, 78.462), LatLng(9.620, 78.458), LatLng(9.615, 78.440), LatLng(9.612, 78.440), LatLng(9.610, 78.440), LatLng(9.609, 78.431),
      LatLng(9.601, 78.425), LatLng(9.601, 78.424), LatLng(9.600, 78.417), LatLng(9.589, 78.412), LatLng(9.590, 78.404), LatLng(9.595, 78.397),
      LatLng(9.586, 78.398), LatLng(9.583, 78.394), LatLng(9.580, 78.382), LatLng(9.571, 78.368), LatLng(9.567, 78.375), LatLng(9.560, 78.373),
      LatLng(9.553, 78.376), LatLng(9.543, 78.373), LatLng(9.536, 78.387), LatLng(9.518, 78.382), LatLng(9.516, 78.376), LatLng(9.507, 78.373),
      LatLng(9.508, 78.366), LatLng(9.512, 78.365), LatLng(9.510, 78.347), LatLng(9.497, 78.339), LatLng(9.495, 78.329), LatLng(9.490, 78.327),
      LatLng(9.473, 78.330), LatLng(9.470, 78.341), LatLng(9.471, 78.347), LatLng(9.468, 78.351), LatLng(9.459, 78.350), LatLng(9.459, 78.348),
      LatLng(9.460, 78.346), LatLng(9.469, 78.339), LatLng(9.468, 78.330), LatLng(9.463, 78.329), LatLng(9.467, 78.311), LatLng(9.464, 78.309),
      LatLng(9.461, 78.308), LatLng(9.460, 78.299), LatLng(9.454, 78.298), LatLng(9.454, 78.300), LatLng(9.453, 78.303), LatLng(9.448, 78.305),
      LatLng(9.442, 78.300), LatLng(9.449, 78.273), LatLng(9.445, 78.228), LatLng(9.447, 78.218), LatLng(9.434, 78.215),
    ],
    [LatLng(9.090, 78.488), LatLng(9.087, 78.492), LatLng(9.091, 78.495), LatLng(9.093, 78.491), LatLng(9.090, 78.488)],
    [LatLng(9.103, 78.535), LatLng(9.106, 78.539), LatLng(9.103, 78.535)],
    [LatLng(9.104, 78.571), LatLng(9.102, 78.577), LatLng(9.109, 78.588), LatLng(9.114, 78.579), LatLng(9.104, 78.571)],
    [LatLng(9.152, 78.693), LatLng(9.152, 78.697), LatLng(9.155, 78.696), LatLng(9.152, 78.693)],
    [LatLng(9.185, 78.704), LatLng(9.185, 78.704), LatLng(9.185, 78.704)],
    [LatLng(9.152, 78.729), LatLng(9.156, 78.731), LatLng(9.152, 78.729)],
    [LatLng(9.159, 78.817), LatLng(9.164, 78.823), LatLng(9.159, 78.817)],
    [LatLng(9.164, 78.824), LatLng(9.167, 78.828), LatLng(9.176, 78.827), LatLng(9.164, 78.824)],
    [LatLng(9.179, 78.899), LatLng(9.184, 78.935), LatLng(9.181, 78.909), LatLng(9.184, 78.906), LatLng(9.179, 78.899)],
    [LatLng(9.183, 78.936), LatLng(9.185, 78.941), LatLng(9.183, 78.936)],
    [LatLng(9.188, 78.966), LatLng(9.184, 78.968), LatLng(9.186, 78.971), LatLng(9.188, 78.966)],
    [
      LatLng(9.197, 79.059), LatLng(9.200, 79.068), LatLng(9.192, 79.086), LatLng(9.200, 79.092), LatLng(9.193, 79.087), LatLng(9.200, 79.082),
      LatLng(9.203, 79.071), LatLng(9.208, 79.069), LatLng(9.207, 79.066), LatLng(9.197, 79.059),
    ],
    [LatLng(9.216, 79.122), LatLng(9.214, 79.129), LatLng(9.215, 79.136), LatLng(9.216, 79.122)],
    [LatLng(9.215, 79.137), LatLng(9.215, 79.138), LatLng(9.215, 79.137)],
    [LatLng(9.213, 79.139), LatLng(9.214, 79.142), LatLng(9.213, 79.139)],
    [LatLng(9.244, 79.179), LatLng(9.241, 79.181), LatLng(9.245, 79.180), LatLng(9.248, 79.185), LatLng(9.248, 79.180), LatLng(9.244, 79.179)],
    [
      LatLng(9.240, 79.182), LatLng(9.233, 79.198), LatLng(9.235, 79.201), LatLng(9.241, 79.201), LatLng(9.233, 79.198), LatLng(9.242, 79.187),
      LatLng(9.240, 79.182),
    ],
    [LatLng(9.243, 79.201), LatLng(9.248, 79.222), LatLng(9.251, 79.218), LatLng(9.249, 79.208), LatLng(9.243, 79.201)],
    [
      LatLng(9.275, 79.204), LatLng(9.273, 79.213), LatLng(9.267, 79.221), LatLng(9.259, 79.221), LatLng(9.262, 79.220), LatLng(9.257, 79.216),
      LatLng(9.252, 79.217), LatLng(9.260, 79.224), LatLng(9.258, 79.257), LatLng(9.249, 79.291), LatLng(9.234, 79.325), LatLng(9.179, 79.415),
      LatLng(9.150, 79.449), LatLng(9.178, 79.425), LatLng(9.251, 79.336), LatLng(9.267, 79.322), LatLng(9.284, 79.315), LatLng(9.295, 79.327),
      LatLng(9.311, 79.335), LatLng(9.319, 79.330), LatLng(9.325, 79.321), LatLng(9.328, 79.311), LatLng(9.320, 79.291), LatLng(9.310, 79.278),
      LatLng(9.294, 79.267), LatLng(9.292, 79.221), LatLng(9.285, 79.216), LatLng(9.280, 79.206), LatLng(9.275, 79.204),
    ],
    [LatLng(9.243, 79.232), LatLng(9.241, 79.239), LatLng(9.244, 79.238), LatLng(9.243, 79.232)],
    [LatLng(9.148, 79.454), LatLng(9.141, 79.461), LatLng(9.148, 79.454), LatLng(9.150, 79.457), LatLng(9.148, 79.454)],
  ];

  /// Returns true when [place] has valid coordinates inside Ramanathapuram District.
  static bool isWithinRamanathapuramDistrict(Place? place) {
    if (place == null || !place.hasValidCoordinates) return false;
    return isWithinRamanathapuramCoordinates(place.latitude, place.longitude);
  }

  /// Returns true when ([latitude], [longitude]) falls inside Ramanathapuram District.
  static bool isWithinRamanathapuramCoordinates(double latitude, double longitude) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < southBound ||
        latitude > northBound ||
        longitude < westBound ||
        longitude > eastBound) {
      return false;
    }

    return ramanathapuramBoundaryRings.any(
      (ring) => _pointInRing(latitude, longitude, ring),
    );
  }

  static bool _pointInRing(double latitude, double longitude, List<LatLng> ring) {
    var inside = false;

    for (var index = 0, previous = ring.length - 1;
        index < ring.length;
        previous = index++) {
      final currentLat = ring[index].latitude;
      final currentLng = ring[index].longitude;
      final previousLat = ring[previous].latitude;
      final previousLng = ring[previous].longitude;

      if (_isOnSegment(
        latitude,
        longitude,
        previousLat,
        previousLng,
        currentLat,
        currentLng,
      )) {
        return true;
      }

      final crossesLatitude = (currentLat > latitude) != (previousLat > latitude);
      if (crossesLatitude &&
          longitude <
              ((previousLng - currentLng) * (latitude - currentLat)) /
                      (previousLat - currentLat) +
                  currentLng) {
        inside = !inside;
      }
    }

    return inside;
  }

  static bool _isOnSegment(
    double latitude,
    double longitude,
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    final cross =
        (longitude - startLng) * (endLat - startLat) -
        (latitude - startLat) * (endLng - startLng);
    if (cross.abs() > 1e-9) return false;

    final minLng = startLng < endLng ? startLng : endLng;
    final maxLng = startLng > endLng ? startLng : endLng;
    final minLat = startLat < endLat ? startLat : endLat;
    final maxLat = startLat > endLat ? startLat : endLat;

    return longitude >= minLng - 1e-9 &&
        longitude <= maxLng + 1e-9 &&
        latitude >= minLat - 1e-9 &&
        latitude <= maxLat + 1e-9;
  }
}
