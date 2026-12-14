import { Component, OnInit, inject } from '@angular/core';
import { StatsService } from './stats.service';

@Component({
  selector: 'app-dashboard',
  standalone: true,
  templateUrl: './dashboard.component.html',
})
export class DashboardComponent implements OnInit {
  protected readonly stats = inject(StatsService);

  ngOnInit(): void {
    this.stats.load();
  }
}
