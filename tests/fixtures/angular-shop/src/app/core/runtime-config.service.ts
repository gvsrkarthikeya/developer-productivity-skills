import { Injectable, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';

@Injectable({ providedIn: 'root' })
export class RuntimeConfigService {
  private readonly http = inject(HttpClient);

  readonly featureFlags = signal<Record<string, boolean>>({});

  async load(): Promise<void> {
    const config = await firstValueFrom(
      this.http.get<{ featureFlags: Record<string, boolean> }>('/assets/runtime-config.json'),
    );
    this.featureFlags.set(config.featureFlags);
  }
}
