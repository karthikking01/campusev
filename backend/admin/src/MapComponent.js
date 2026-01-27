import React, { useState, useEffect, useCallback } from 'react';
import { GoogleMap, useJsApiLoader, Marker, InfoWindow } from '@react-google-maps/api';
import { collection, onSnapshot, addDoc, updateDoc, deleteDoc, doc, serverTimestamp } from 'firebase/firestore';
import { db } from './firebase';

const containerStyle = {
    width: '100%',
    height: '500px'
};

const center = {
    lat: 31.39615,
    lng: 75.53535
};

function MapComponent() {
    const { isLoaded } = useJsApiLoader({
        id: 'google-map-script',
        googleMapsApiKey: process.env.REACT_APP_GOOGLE_MAPS_API_KEY
    });

    const [map, setMap] = useState(null);
    const [stops, setStops] = useState([]);

    // State for new stop creation
    const [tempStop, setTempStop] = useState(null);
    const [newStopName, setNewStopName] = useState('');

    // State for existing marker selection (Edit/Delete)
    const [selectedMarker, setSelectedMarker] = useState(null);
    const [editName, setEditName] = useState('');

    useEffect(() => {
        const unsubscribe = onSnapshot(collection(db, 'stops'), (snapshot) => {
            const stopsData = snapshot.docs.map(doc => ({
                id: doc.id,
                ...doc.data()
            }));
            setStops(stopsData);
        });

        return () => unsubscribe();
    }, []);

    const onLoad = useCallback(function callback(map) {
        setMap(map);
    }, []);

    const onUnmount = useCallback(function callback(map) {
        setMap(null);
    }, []);

    const handleMapClick = (event) => {
        const lat = event.latLng.lat();
        const lng = event.latLng.lng();
        setTempStop({ lat, lng });
        setNewStopName(''); // Reset name
    };

    const confirmAddStop = async () => {
        if (!newStopName.trim() || !tempStop) return;

        try {
            await addDoc(collection(db, "stops"), {
                name: newStopName,
                lat: tempStop.lat,
                lng: tempStop.lng,
                type: "pickup_dropoff",
                createdAt: serverTimestamp()
            });
            setTempStop(null);
            setNewStopName('');
        } catch (e) {
            console.error("Error adding document: ", e);
            alert("Error adding stop");
        }
    };

    const handleMarkerClick = (stop) => {
        setSelectedMarker(stop);
        setEditName(stop.name);
        setTempStop(null); // Ensure creation window is closed
    };

    const handleUpdateStop = async () => {
        if (!editName.trim() || !selectedMarker) return;
        try {
            const stopRef = doc(db, "stops", selectedMarker.id);
            // Check if updateDoc is imported? Yes it is in imports (line 3)
            // Wait, previous file content line 3: import { ... updateDoc ?? }
            // Let me check imports first.
            // Line 3: import { collection, onSnapshot, addDoc, deleteDoc, doc, serverTimestamp } from 'firebase/firestore';
            // updateDoc is MISSING from imports!
            // I must add it.

            // I'll assume I need to fix imports separately or rely on it being there?
            // No, I must fix imports.
            // I'll use multi_replace if I can, or just replace this block first and then fix imports.
            // Actually I should fix imports first or include import fix in previous step?
            // The previous step was just state.

            // I will use `updateDoc` here and assume I'll fix imports in next step or use Fully Qualified if possible (not in JS).
            // Let's rely on fixing imports in a separate step immediately after this.

            await updateDoc(stopRef, {
                name: editName
            });
            setSelectedMarker(null);
        } catch (e) {
            console.error("Error updating stop: ", e);
            alert("Error updating stop");
        }
    };

    const handleDeleteStop = async () => {
        if (!selectedMarker) return;
        try {
            await deleteDoc(doc(db, "stops", selectedMarker.id));
            setSelectedMarker(null);
        } catch (e) {
            console.error("Error deleting stop: ", e);
            alert("Error deleting stop");
        }
    };

    return isLoaded ? (
        <GoogleMap
            mapContainerStyle={containerStyle}
            center={center}
            zoom={17} // Increased zoom for better 3D effect
            onLoad={onLoad}
            onUnmount={onUnmount}
            onClick={handleMapClick}
            options={{
                tilt: 45,
                heading: 0,
                mapId: 'DEMO_MAP_ID' // Required for cloud styling if we use it, but basic tilt works without
            }}
        >
            {stops.map(stop => (
                <Marker
                    key={stop.id}
                    position={{ lat: stop.lat, lng: stop.lng }}
                    title={stop.name}
                    onClick={() => handleMarkerClick(stop)}
                />
            ))}

            {selectedMarker && (
                <InfoWindow
                    position={{ lat: selectedMarker.lat, lng: selectedMarker.lng }}
                    onCloseClick={() => setSelectedMarker(null)}
                >
                    <div style={{ padding: '10px' }}>
                        <h4>Edit Stop</h4>
                        <input
                            type="text"
                            value={editName}
                            onChange={(e) => setEditName(e.target.value)}
                            style={{ marginBottom: '10px', width: '100%', padding: '5px' }}
                        />
                        <div style={{ display: 'flex', gap: '5px', justifyContent: 'flex-end' }}>
                            <button
                                onClick={handleDeleteStop}
                                style={{ padding: '5px 10px', backgroundColor: '#FF5252', color: 'white', border: 'none', borderRadius: '4px' }}
                            >
                                Delete
                            </button>
                            <button
                                onClick={handleUpdateStop}
                                style={{ padding: '5px 10px', backgroundColor: '#2196F3', color: 'white', border: 'none', borderRadius: '4px' }}
                            >
                                Save
                            </button>
                        </div>
                    </div>
                </InfoWindow>
            )}

            {tempStop && (
                <InfoWindow
                    position={tempStop}
                    onCloseClick={() => setTempStop(null)}
                >
                    <div style={{ padding: '10px' }}>
                        <h4>Add New Stop</h4>
                        <input
                            type="text"
                            placeholder="Enter stop name"
                            value={newStopName}
                            onChange={(e) => setNewStopName(e.target.value)}
                            style={{ marginBottom: '10px', width: '100%', padding: '5px' }}
                            autoFocus
                            onKeyDown={(e) => e.key === 'Enter' && confirmAddStop()}
                        />
                        <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '5px' }}>
                            <button onClick={() => setTempStop(null)} style={{ padding: '5px 10px' }}>Cancel</button>
                            <button
                                onClick={confirmAddStop}
                                style={{ padding: '5px 10px', backgroundColor: '#4CAF50', color: 'white', border: 'none', borderRadius: '4px' }}
                            >
                                Add Stop
                            </button>
                        </div>
                    </div>
                </InfoWindow>
            )}
        </GoogleMap>
    ) : <></>;
}

export default React.memo(MapComponent);
