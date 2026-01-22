export interface User {
    uid: string;
    email: string;
    role: 'student' | 'driver' | 'admin';
    trustScore: number;
    priorityHistory: PriorityClaim[];
}

export interface PriorityClaim {
    timestamp: number;
    type: 'medical' | 'luggage';
    rideId: string;
}

export interface Passenger {
    uid: string;
    pickup: string; // Stop ID
    drop: string;
    priorityType: 'standard' | 'medical' | 'luggage';
    hasLuggage: boolean;
}

export interface Ride {
    rideId: string;
    status: 'pending' | 'pooled' | 'active' | 'completed';
    passengers: Passenger[];
    driverId?: string;
    currentRoute: GeoPoint[];
}

export interface GeoPoint {
    latitude: number;
    longitude: number;
}

export interface Report {
    reportId: string;
    driverId: string;
    studentId: string;
    rideId: string;
    reason: string;
    timestamp: number;
    status: 'pending' | 'reviewed';
}
