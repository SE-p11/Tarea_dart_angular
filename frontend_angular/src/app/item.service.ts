import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';

// Define la estructura de cada dato (debe coincidir con el Backend en Dart)
export interface Item {
    id: number;
    title: string;
}

@Injectable({ providedIn: 'root' })
export class ItemService {
    // Inyectamos HttpClient para hacer peticiones web y definimos la ruta de la API
    private http = inject(HttpClient);
    private apiUrl = 'http://localhost:8080/items';

    // GET: Obtiene la lista completa de elementos desde el servidor
    getAll(): Observable<Item[]> {
        return this.http.get<Item[]>(this.apiUrl);
    }

    // POST: Envía un nuevo título al servidor para crear un registro
    create(title: string): Observable<Item> {
        return this.http.post<Item>(this.apiUrl, { title });
    }

    // PUT: Actualiza el título de un elemento específico mediante su ID
    update(id: number, title: string): Observable<Item> {
        return this.http.put<Item>(`${this.apiUrl}/${id}`, { title });
    }

    // DELETE: Elimina un registro del servidor según su ID
    delete(id: number): Observable<Item> {
        return this.http.delete<Item>(`${this.apiUrl}/${id}`);
    }
}
