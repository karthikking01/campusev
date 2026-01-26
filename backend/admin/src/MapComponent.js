import React, { useState, useEffect, useCallback } from 'react';
import { GoogleMap, useJsApiLoader, Marker } from '@react-google-maps/api';
import { collection, onSnapshot, addDoc, deleteDoc, doc, serverTimestamp } from 'firebase/firestore';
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

    const handleMapClick = async (event) => {
        const lat = event.latLng.lat();
        const lng = event.latLng.lng();

        // Prompt for stop name (simple for now)
        const name = window.prompt("Enter stop name:", "New Stop");
        if (name) {
            try {
                await addDoc(collection(db, "stops"), {
                    name,
                    lat,
                    lng,
                    type: "pickup_dropoff", // Default type
                    createdAt: serverTimestamp()
                });
            } catch (e) {
                console.error("Error adding document: ", e);
                alert("Error adding stop");
            }
        }
    };

    const handleMarkerClick = async (id, name) => {
        if (window.confirm(`Delete stop "${name}"?`)) {
            try {
                await deleteDoc(doc(db, "stops", id));
            } catch (e) {
                console.error("Error deleting document: ", e);
                alert("Error deleting stop");
            }
        }
    };

    return isLoaded ? (
        <GoogleMap
            mapContainerStyle={containerStyle}
            center={center}
            zoom={14}
            onLoad={onLoad}
            onUnmount={onUnmount}
            onClick={handleMapClick}
        >
            {stops.map(stop => (
                <Marker
                    key={stop.id}
                    position={{ lat: stop.lat, lng: stop.lng }}
                    title={stop.name}
                    onClick={() => handleMarkerClick(stop.id, stop.name)}
                />
            ))}
        </GoogleMap>
    ) : <></>;
}

export default React.memo(MapComponent);
