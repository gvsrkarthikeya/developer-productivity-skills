import { TestBed } from '@angular/core/testing';
import { HttpClientTestingModule, HttpTestingController } from '@angular/common/http/testing';
import { environment } from '../../environments/environment';
import { StatsService } from './stats.service';

describe('StatsService', () => {
  let service: StatsService;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({ imports: [HttpClientTestingModule] });
    service = TestBed.inject(StatsService);
    http = TestBed.inject(HttpTestingController);
  });

  it('maps the API response to a summary', () => {
    service.load();
    http.expectOne(`${environment.apiUrl}/stats`).flush({ total_orders: 3, revenue_cents: 1250 });
    expect(service.summary()).toEqual({ totalOrders: 3, revenue: 12.5 });
  });
});
