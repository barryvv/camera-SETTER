import Foundation

public enum EVEstimator {
    /// Incident-light EV at ISO 100. This is the gray-card exposure, not what a reflected meter reports.
    public static func ambientEV(light: LightCondition, weather: Weather) -> Double {
        var ev = light.baseEV
        switch weather {
        case .clear:
            break
        case .cloudy:
            if light.isStrongDaylight {
                ev -= 1
            } else if light == .goldenHour {
                ev -= 0.4
            }
        case .rain:
            if light.isStrongDaylight {
                ev -= 1.7
            } else if light == .goldenHour || light == .overcast {
                ev -= 1
            } else if light != .darkSky {
                ev -= 0.6
            }
        case .snow:
            // Snow adds fill. It does not by itself mean "open up": that error belongs to the reflected meter.
            if light == .harshNoon || light == .brightDay || light == .goldenHour || light == .overcast {
                ev += 0.3
            } else if light == .blueHour || light == .night {
                ev += 0.3
            }
        case .fog:
            if light != .darkSky {
                ev -= 1
            }
        }
        return ev
    }

    /// How many stops a reflected meter will underexpose relative to the incident reading.
    /// Positive means the meter wants a darker picture than we do, so exposure compensation is positive.
    public static func meterBias(weather: Weather, backlightStops: Double) -> Double {
        var bias = 0.0
        switch weather {
        case .snow:
            bias += 1
        case .fog:
            bias += 0.5
        default:
            break
        }
        bias += max(backlightStops, 0)
        return bias
    }
}
