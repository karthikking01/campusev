import React, { useState, useEffect } from 'react';
import MapComponent from './MapComponent';

import { collection, onSnapshot, doc, updateDoc } from 'firebase/firestore';
import { db } from './firebase';

function AdminDashboard({ onLogout }) {
    const [users, setUsers] = useState([]);
    const [rides, setRides] = useState([]);
    const [searchTerm, setSearchTerm] = useState('');

    // Password Change State
    const [showPasswordModal, setShowPasswordModal] = useState(false);
    const [newPassword, setNewPassword] = useState('');

    useEffect(() => {
        const unsubscribeUsers = onSnapshot(collection(db, 'users'), (snapshot) => {
            const usersData = snapshot.docs.map(doc => ({
                uid: doc.id,
                ...doc.data()
            }));
            setUsers(usersData);
        });

        const unsubscribeRides = onSnapshot(collection(db, 'ride_requests'), (snapshot) => {
            const ridesData = snapshot.docs.map(doc => ({
                id: doc.id,
                ...doc.data()
            }));
            setRides(ridesData);
        });

        return () => {
            unsubscribeUsers();
            unsubscribeRides();
        };
    }, []);

    // Logic: High Frequency > 3 medical rides/week
    const highFreqUsers = users.filter(u => (u.medicalRidesThisWeek || 0) > 3);

    const [isActiveRidesOpen, setIsActiveRidesOpen] = useState(true);

    // Active Rides: 
    // - Always show Pending/Accepted/InProgress
    // - Show Completed/Cancelled for 1 hour after update
    const activeRides = rides.filter(r => {
        if (!r.status) return false;
        // Strictly exclude archived rides
        return !['completed', 'cancelled', 'cancelled_by_student'].includes(r.status);
    });

    // Filter Users for Search
    const filteredUsers = users.filter(u =>
        searchTerm && (
            (u.name && u.name.toLowerCase().includes(searchTerm.toLowerCase())) ||
            (u.email && u.email.toLowerCase().includes(searchTerm.toLowerCase()))
        )
    );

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

    const handleChangePassword = async (e) => {
        e.preventDefault();
        try {
            const docRef = doc(db, 'admin_settings', 'credentials');
            await updateDoc(docRef, { password: newPassword });
            alert("Password updated successfully!");
            setShowPasswordModal(false);
            setNewPassword('');
        } catch (error) {
            console.error("Error updating password:", error);
            alert("Failed to update password.");
        }
    };

    const [darkMode, setDarkMode] = useState(false);

    // Dark Mode Styles
    const theme = {
        bg: darkMode ? '#121212' : '#ffffff',
        text: darkMode ? '#e0e0e0' : '#000000',
        panelBg: darkMode ? '#1e1e1e' : '#ffffff',
        borderColor: darkMode ? '#333333' : '#cccccc',
        tableRowBorder: darkMode ? '#333333' : '#eeeeee',
        buttonBg: darkMode ? '#333333' : '#e0e0e0',
        inputBg: darkMode ? '#333333' : '#ffffff',
        inputText: darkMode ? '#ffffff' : '#000000',
    };

    return (
        <div style={{ padding: '20px', fontFamily: 'Arial', backgroundColor: theme.bg, color: theme.text, minHeight: '100vh', transition: 'all 0.3s ease' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '20px' }}>
                <h1>CampusEV Admin Dashboard</h1>
                <button
                    onClick={() => setDarkMode(!darkMode)}
                    style={{ padding: '8px 16px', cursor: 'pointer', borderRadius: '4px', border: 'none', backgroundColor: theme.buttonBg, color: theme.text }}
                >
                    {darkMode ? '☀️ Light Mode' : '🌙 Dark Mode'}
                </button>
                <div style={{ marginLeft: '10px' }}>
                    <button
                        onClick={() => setShowPasswordModal(true)}
                        style={{ marginRight: '10px', padding: '8px 16px', cursor: 'pointer', borderRadius: '4px', border: 'none', backgroundColor: '#3b82f6', color: 'white' }}
                    >
                        Change Password
                    </button>
                    <button
                        onClick={onLogout}
                        style={{ padding: '8px 16px', cursor: 'pointer', borderRadius: '4px', border: 'none', backgroundColor: '#ef4444', color: 'white' }}
                    >
                        Logout
                    </button>
                </div>
            </div>

            {/* Password Change Modal */}
            {showPasswordModal && (
                <div style={{
                    position: 'fixed', top: 0, left: 0, right: 0, bottom: 0,
                    backgroundColor: 'rgba(0,0,0,0.5)', display: 'flex', justifyContent: 'center', alignItems: 'center', zIndex: 1000
                }}>
                    <div style={{ backgroundColor: theme.panelBg, padding: '20px', borderRadius: '8px', width: '300px', border: `1px solid ${theme.borderColor}` }}>
                        <h3>Change Admin Password</h3>
                        <form onSubmit={handleChangePassword}>
                            <input
                                type="password"
                                placeholder="New Password"
                                value={newPassword}
                                onChange={(e) => setNewPassword(e.target.value)}
                                style={{ width: '100%', padding: '8px', marginBottom: '10px', borderRadius: '4px', border: '1px solid #ccc' }}
                                required
                            />
                            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '10px' }}>
                                <button
                                    type="button"
                                    onClick={() => setShowPasswordModal(false)}
                                    style={{ padding: '6px 12px', cursor: 'pointer', backgroundColor: 'gray', color: 'white', border: 'none', borderRadius: '4px' }}
                                >
                                    Cancel
                                </button>
                                <button
                                    type="submit"
                                    style={{ padding: '6px 12px', cursor: 'pointer', backgroundColor: 'blue', color: 'white', border: 'none', borderRadius: '4px' }}
                                >
                                    Save
                                </button>
                            </div>
                        </form>
                    </div>
                </div>
            )}

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '20px' }}>

                {/* High Frequency Users Panel */}
                <div style={{ border: `1px solid ${theme.borderColor}`, padding: '15px', borderRadius: '8px', backgroundColor: theme.panelBg }}>
                    <h2 style={{ color: 'red' }}>High Frequency Priority Users (&gt;3/week)</h2>
                    {highFreqUsers.length === 0 ? <p>No alerts.</p> : (
                        <ul style={{ listStyle: 'none', padding: 0 }}>
                            {highFreqUsers.map(user => (
                                <li key={user.uid} style={{ borderBottom: `1px solid ${theme.tableRowBorder}`, padding: '10px 0' }}>
                                    <strong>{user.name}</strong> ({user.email})<br />
                                    <small>Medical Rides: {user.medicalRidesThisWeek}</small>
                                </li>
                            ))}
                        </ul>
                    )}
                </div>

                {/* Active Rides Panel */}
                <div style={{ border: `1px solid ${theme.borderColor}`, padding: '15px', borderRadius: '8px', backgroundColor: theme.panelBg }}>
                    <div
                        style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', cursor: 'pointer' }}
                        onClick={() => setIsActiveRidesOpen(!isActiveRidesOpen)}
                    >
                        <h2>Active Rides</h2>
                        <span>{isActiveRidesOpen ? '▼' : '▶'}</span>
                    </div>

                    {isActiveRidesOpen && (
                        activeRides.length === 0 ? (
                            <p style={{ fontStyle: 'italic', color: 'gray' }}>No users actively riding</p>
                        ) : (
                            <ul style={{ listStyle: 'none', padding: 0 }}>
                                {activeRides.map(ride => (
                                    <li key={ride.id} style={{ borderBottom: `1px solid ${theme.tableRowBorder}`, padding: '10px 0' }}>
                                        <strong>{ride.studentName}</strong> <br />
                                        <span style={{
                                            padding: '2px 6px',
                                            borderRadius: '4px',
                                            backgroundColor: ride.status === 'accepted' ? 'green' :
                                                ['completed', 'cancelled'].includes(ride.status) ? 'gray' : 'orange',
                                            color: 'white',
                                            fontSize: '0.8em'
                                        }}>
                                            {ride.status ? ride.status.toUpperCase() : 'UNKNOWN'}
                                        </span>
                                        <span style={{ marginLeft: '10px', fontSize: '0.9em' }}>
                                            {ride.pickup} &rarr; {ride.drop}
                                        </span>
                                    </li>
                                ))}
                            </ul>
                        )
                    )}
                </div>
            </div>

            {/* User Search & Management Panel */}
            <div style={{ marginTop: '20px', border: `1px solid ${theme.borderColor}`, padding: '15px', borderRadius: '8px', backgroundColor: theme.panelBg }}>
                <h2>Search & Manage Users</h2>
                <input
                    type="text"
                    placeholder="Search by name or email..."
                    value={searchTerm}
                    onChange={(e) => setSearchTerm(e.target.value)}
                    style={{
                        width: '100%',
                        padding: '10px',
                        fontSize: '16px',
                        marginBottom: '15px',
                        backgroundColor: theme.inputBg,
                        color: theme.inputText,
                        border: `1px solid ${theme.borderColor}`,
                        borderRadius: '4px'
                    }}
                />

                {searchTerm && (
                    <table style={{ width: '100%', borderCollapse: 'collapse' }}>
                        <thead>
                            <tr style={{ textAlign: 'left' }}>
                                <th>Name</th>
                                <th>Email</th>
                                <th>Trust Score</th>
                                <th>Action</th>
                            </tr>
                        </thead>
                        <tbody>
                            {filteredUsers.length === 0 ? (
                                <tr><td colSpan="4" style={{ padding: '10px', textAlign: 'center' }}>No users found matching "{searchTerm}"</td></tr>
                            ) : (
                                filteredUsers.map(user => (
                                    <tr key={user.uid} style={{ borderBottom: `1px solid ${theme.tableRowBorder}` }}>
                                        <td style={{ padding: '8px 0' }}>{user.name}</td>
                                        <td style={{ padding: '8px 0' }}>{user.email}</td>
                                        <td style={{ padding: '8px 0', color: user.trustScore < 60 ? 'red' : 'green' }}>
                                            {user.trustScore}
                                        </td>
                                        <td>
                                            {user.trustScore < 100 && (
                                                <button
                                                    onClick={() => handleRestoreTrust(user.uid)}
                                                    style={{ cursor: 'pointer', padding: '5px 10px', backgroundColor: theme.buttonBg, color: theme.text, border: 'none', borderRadius: '4px' }}
                                                >
                                                    Restore
                                                </button>
                                            )}
                                        </td>
                                    </tr>
                                ))
                            )}
                        </tbody>
                    </table>
                )}
                {!searchTerm && <p style={{ color: 'gray' }}>Type to search for a user to manage their trust score.</p>}
            </div>

            {/* Map Management Panel */}
            <div style={{ marginTop: '20px', border: `1px solid ${theme.borderColor}`, padding: '15px', borderRadius: '8px', backgroundColor: theme.panelBg }}>
                <h2>Pickup & Drop-off Points</h2>
                <p>Click on the map to add a stop. Click on a marker to remove it.</p>
                <MapComponent />
            </div>
        </div >
    );
}

export default AdminDashboard;
