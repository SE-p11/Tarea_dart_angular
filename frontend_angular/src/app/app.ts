import { Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Item, ItemService } from './item.service';

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [FormsModule],
  templateUrl: './app.html',
  styleUrl: './app.css'
})

export class App implements OnInit {
  private service = inject(ItemService);

  items: Item[] = [];
  tituloInput = '';
  editandoId: number | null = null;

  ngOnInit(): void {
    this.cargarItems();
  }

  cargarItems(): void {
    this.service.getAll().subscribe((data) => (this.items = data));
  }

  guardar(): void {
    const limpio = this.tituloInput.trim();
    if (!limpio) return;

    if (this.editandoId !== null) {
      this.service.update(this.editandoId, limpio).subscribe(() => {
        this.cancelarEdicion();
        this.cargarItems();
      });
    } else {
      this.service.create(limpio).subscribe(() => {
        this.tituloInput = '';
        this.cargarItems();
      });
    }
  }

  iniciarEdicion(item: Item): void {
    this.editandoId = item.id;
    this.tituloInput = item.title;
  }

  cancelarEdicion(): void {
    this.editandoId = null;
    this.tituloInput = '';
  }

  eliminar(id: number): void {
    this.service.delete(id).subscribe(() => this.cargarItems());
  }
}