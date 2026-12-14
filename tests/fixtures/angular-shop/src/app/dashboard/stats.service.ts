import { Injectable, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { catchError, map, of } from 'rxjs';
import { environment } from '../../environments/environment';
import { StatsDto, StatsSummary } from './stats.model';

@Injectable({ providedIn: 'root' })
export class StatsService {
  private readonly http = inject(HttpClient);

  readonly summary = signal<StatsSummary | null>(null);
  readonly error = signal<string | null>(null);

  load(): void {
    this.http
      .get<StatsDto>(`${environment.apiUrl}/stats`)
      .pipe(
        map((dto) => ({ totalOrders: dto.total_orders, revenue: dto.revenue_cents / 100 })),
        catchError(() => {
          this.error.set('Could not load statistics.');
          return of(null);
        }),
      )
      .subscribe((summary) => {
        if (summary) {
          this.summary.set(summary);
        }
      });
  }
}
