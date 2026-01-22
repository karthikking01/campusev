import React, { useState, useEffect } from 'react';

// Mock Data
const mockUsers = [
    { uid: '1', name: 'Student A', email: 'a@university.edu', trustScore: 40, medicalRidesThisWeek: 5 },
    { uid: '2', name: 'Student B', email: 'b@university.edu', trustScore: 100, medicalRidesThisWeek: 1 },
    { uid: '3', name: 'Student C', email: 'c@university.edu', trustScore: 80, medicalRidesThisWeek: 4 },
];

function AdminDashboard() {
    const [users, setUsers] = useState(mockUsers);

    // Logic: High Frequency > 3 medical rides/week
    const highFreqUsers = users.filter(u => u.medicalRidesThisWeek > 3);

    const handleRestoreTrust = (uid) => {
        // In real app: Call Cloud Function or Update Firestore
        const updatedUsers = users.map(u => {
            if (u.uid === uid) {
                return { ...u, trustScore: 100 };
            }
            return u;
        });
        setUsers(updatedUsers);
        alert(`Trust Score for user ${uid} restored to 100.`);
    };

    return (
        <div style={{ padding: '20px', fontFamily: 'Arial' }}>
            <h1>CampusEV Admin Dashboard</h1>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '20px' }}>

                {/* High Frequency Users Panel */}
                <div style={{ border: '1px solid #ccc', padding: '15px', borderRadius: '8px' }}>
                    <h2 style={{ color: 'red' }}>High Frequency Priority Users (>3/week)</h2>
                    {highFreqUsers.length === 0 ? <p>No alerts.</p> : (
                        <ul style={{ listStyle: 'none', padding: 0 }}>
                            {highFreqUsers.map(user => (
                                <li key={user.uid} style={{ borderBottom: '1px solid #eee', padding: '10px 0' }}>
                                    <strong>{user.name}</strong> ({user.email})<br />
                                    <small>Medical Rides: {user.medicalRidesThisWeek}</small>
                                </li>
                            ))}
                        </ul>
                    )}
                </div>

                {/* Trust Score Management Panel */}
                <div style={{ border: '1px solid #ccc', padding: '15px', borderRadius: '8px' }}>
                    <h2>User Trust Management</h2>
                    <table style={{ width: '100%', borderCollapse: 'collapse' }}>
                        <thead>
                            <tr style={{ textAlign: 'left' }}>
                                <th>Name</th>
                                <th>Score</th>
                                <th>Action</th>
                            </tr>
                        </thead>
                        <tbody>
                            {users.map(user => (
                                <tr key={user.uid} style={{ borderBottom: '1px solid #eee' }}>
                                    <td style={{ padding: '8px 0' }}>{user.name}</td>
                                    <td style={{ padding: '8px 0', color: user.trustScore < 60 ? 'red' : 'green' }}>
                                        {user.trustScore}
                                    </td>
                                    <td>
                                        {user.trustScore < 100 && (
                                            <button
                                                onClick={() => handleRestoreTrust(user.uid)}
                                                style={{ cursor: 'pointer', padding: '5px 10px', backgroundColor: '#e0e0e0', border: 'none', borderRadius: '4px' }}
                                            >
                                                Restore
                                            </button>
                                        )}
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    );
}

export default AdminDashboard;
