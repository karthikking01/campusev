import React, { useState, useEffect } from 'react';
import MapComponent from './MapComponent';

import { collection, onSnapshot, doc, updateDoc } from 'firebase/firestore';
import { db } from './firebase';

function AdminDashboard() {
    const [users, setUsers] = useState([]);

    useEffect(() => {
        const unsubscribe = onSnapshot(collection(db, 'users'), (snapshot) => {
            const usersData = snapshot.docs.map(doc => ({
                uid: doc.id,
                ...doc.data()
            }));
            setUsers(usersData);
        });

        return () => unsubscribe();
    }, []);

    // Logic: High Frequency > 3 medical rides/week
    const highFreqUsers = users.filter(u => (u.medicalRidesThisWeek || 0) > 3);

    const handleRestoreTrust = async (uid) => {
        try {
            const userRef = doc(db, 'users', uid);
            await updateDoc(userRef, {
                trustScore: 100
            });
            alert(`Trust Score for user ${uid} restored to 100.`);
        } catch (error) {
            console.error("Error updating trust score:", error);
            alert("Failed to restore trust score.");
        }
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

            {/* Map Management Panel */}
            <div style={{ marginTop: '20px', border: '1px solid #ccc', padding: '15px', borderRadius: '8px' }}>
                <h2>Pickup & Drop-off Points</h2>
                <p>Click on the map to add a stop. Click on a marker to remove it.</p>
                <MapComponent />
            </div>
        </div >
    );
}

export default AdminDashboard;
